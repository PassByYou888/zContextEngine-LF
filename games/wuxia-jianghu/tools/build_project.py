# -*- coding: utf-8 -*-
"""Build project.json for the Wuxia Jianghu (武侠仿真) sample game."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "project.json")

USES = "uses Bytecode, DataFrameEngine, ContextEngine, CoreClasses, System, Game, Variants;"


def code(text):
    return [ln.rstrip() for ln in text.strip("\n").splitlines()]


def script(text):
    return {"active": True, "style": "pascal", "code": [USES, ""] + code(text)}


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
    Game.InterfaceEngine.PostTextInfo('店小二压低声音：“山道上来了一伙小贼，专劫单身过客。少侠若要出城，可得留神。”');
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
    Game.InterfaceEngine.PostTextInfo('店小二笑着说：“山道小贼的事，您不是已经打听过了嘛。”');
  Game.InterfaceEngine.OpenMenu('menu_inn');
end;

procedure OnMenuAskWell(UserData : Variant);
begin
  if Game.NM_RumorWell.AsInteger = 0 then
  begin
    Game.NM_RumorWell.AsInteger := 1;
    Game.InterfaceEngine.PostTextInfo('邻桌的老镖师插话：“黑风寨后头有个古井村，村口那口老井，夜里常泛幽光。”');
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
     "江湖传闻，近来山道上不太平……"],
    [
        sub_node(101, "向店小二打听消息", "弹出子菜单：打听山贼 / 古井传闻 / 买金疮药 / 壮行酒。",
                 "True", "Game.InterfaceEngine.OpenMenu('menu_inn');", "0:1"),
        sub_node(102, "在客栈休整", "花 1 两银子歇一晚，气血与内力回满。",
                 "True",
                 """if Game.NM_Silver.AsInteger >= 1 then
begin
  Game.NM_Silver.AsInteger := Game.NM_Silver.AsInteger - 1;
  Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;
  Game.NM_Qi.AsInteger := 60;
  Game.InterfaceEngine.PostTextInfo('你在客房歇了一晚，醒来时精神饱满。');
end
else
  Game.InterfaceEngine.PostTextInfo('囊中羞涩，掌柜只让你在柴房靠了一夜，气力恢复了些。');
Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;""", "0:1"),
        sub_node(103, "离开客栈，前往江湖山道", "踏上临安城外的山道，开始闯荡江湖。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你背起长剑，推门走入暮色。');", "0:2"),
    ],
    images=["img/inn.png"], bgm="audio/theme.wav",
    extra_script_procs=inn_script_procs,
    inhere_body="""\
  if (not Game.T_Wander.IsOpened) and (not Game.T_Wander.IsFinished) then
  begin
    Game.T_Wander.Open;
    Game.InterfaceEngine.SetCurrentTask(Game.T_Wander);
  end;"""
)

road_procs = """
procedure OnBanditWin(UserData : Variant);
begin
  Game.NM_BanditBeaten.AsInteger := 1;
  Game.NM_Fame.AsInteger := Game.NM_Fame.AsInteger + 8;
  Game.NM_Silver.AsInteger := Game.NM_Silver.AsInteger + 3;
  if Game.NM_HP.AsInteger + 15 <= Game.NM_MaxHP.AsInteger then
    Game.NM_HP.AsInteger := Game.NM_HP.AsInteger + 15
  else
    Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;
  Game.InterfaceEngine.PostTextInfo('小贼丢下刀跪地求饶，把身上的碎银全掏了出来。你得到了 3 两银子和 8 点江湖声望。');
  if (not Game.T_Bandit.IsOpened) then
    Game.T_Bandit.Open;
  if (not Game.T_Bandit.IsFinished) then
    Game.T_Bandit.Finish;
  Game.InterfaceEngine.PostTextInfo('山道尽头露出黑风寨的轮廓。');
end;

procedure OnBanditLose(UserData : Variant);
begin
  Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;
  Game.NM_Qi.AsInteger := 60;
  Game.InterfaceEngine.PostTextInfo('你被小贼逼退，跌跌撞撞回到山道口。调匀气息后，伤势已无大碍，可以再战。');
end;

procedure OnBanditFlee(UserData : Variant);
begin
  Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;
  Game.NM_Qi.AsInteger := 60;
  Game.InterfaceEngine.PostTextInfo('你抽身退回山道口，小贼没有追来。稍作调息，气血已复。');
end;
"""

scene_road = interactive_node(
    2, "江湖山道",
    ["官道渐渐窄成山道，两侧老松在风里低语。", "前方树影一晃，跳出一个蒙面小贼，横刀拦路。",
     "山道尽头，隐约能看见黑风寨的灯火。"],
    [
        sub_node(201, "迎战拦路小贼", "回合对决模式：出剑 / 绝招 / 守势 / 调息。",
                 "Game.NM_BanditBeaten.AsInteger = 0",
                 "Game.InterfaceEngine.PostTextInfo('你按住剑柄，踏前一步。');", "0:2",
                 battle="bandit_duel"),
        sub_node(202, "沿山道深入山寨", "小贼已除，向黑风寨方向进发。",
                 "Game.NM_BanditBeaten.AsInteger = 1",
                 "Game.InterfaceEngine.PostTextInfo('你穿过山道，向山寨方向走去。');", "0:3"),
        sub_node(203, "返回临安客栈", "回客栈休整或向店小二打听消息。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你转身沿来路返回临安客栈。');", "0:1"),
    ],
    images=["img/road.png"], videos=["video/road_intro.mp4"], bgm="audio/road.wav",
    extra_script_procs=road_procs,
    inhere_body="""\
  if (Game.NM_BanditBeaten.AsInteger = 0) and (not Game.T_Bandit.IsFinished) then
  begin
    if not Game.T_Bandit.IsOpened then
      Game.T_Bandit.Open;
    Game.InterfaceEngine.SetCurrentTask(Game.T_Bandit);
  end;"""
)

stronghold_procs = """
procedure OnChiefWin(UserData : Variant);
begin
  Game.NM_ChiefBeaten.AsInteger := 1;
  Game.NM_Fame.AsInteger := Game.NM_Fame.AsInteger + 20;
  Game.NM_Silver.AsInteger := Game.NM_Silver.AsInteger + 8;
  if Game.NM_HP.AsInteger + 20 <= Game.NM_MaxHP.AsInteger then
    Game.NM_HP.AsInteger := Game.NM_HP.AsInteger + 20
  else
    Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;
  Game.InterfaceEngine.PostTextInfo('山匪头目掷刀认输。你搜出 8 两银子，江湖声望大涨 20 点。');
  if not Game.T_Chief.IsOpened then
    Game.T_Chief.Open;
  if not Game.T_Chief.IsFinished then
    Game.T_Chief.Finish;
  if (not Game.T_Well.IsOpened) and (not Game.T_Well.IsFinished) then
    Game.T_Well.Open;
  if not Game.T_Well.IsFinished then
    Game.InterfaceEngine.SetCurrentTask(Game.T_Well);
  Game.InterfaceEngine.PostTextInfo('寨后有一条小路，通向山下的古井村。');
end;

procedure OnChiefLose(UserData : Variant);
begin
  Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;
  Game.NM_Qi.AsInteger := 60;
  Game.InterfaceEngine.PostTextInfo('山匪头目攻势凌厉，你退下山道调息。气血与内力已经恢复，可以再挑战。');
end;

procedure OnChiefFlee(UserData : Variant);
begin
  Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;
  Game.NM_Qi.AsInteger := 60;
  Game.InterfaceEngine.PostTextInfo('你虚晃一剑退出寨门。调匀气息后，气血与内力恢复如初。');
end;
"""

scene_stronghold = interactive_node(
    3, "黑风寨入口",
    ["黑风寨依山而建，木栅上挂着两盏摇曳的火盆。", "寨门大开，一个满脸横肉的山匪头目提着鬼头刀走出来。",
     "他每踏一步，地面都像跟着震了一下。"],
    [
        sub_node(301, "挑战山匪头目", "见招拆招模式：看破意图，用破招 / 格挡 / 抢攻 / 养气克制。",
                 "(Game.NM_BanditBeaten.AsInteger = 1) and (Game.NM_ChiefBeaten.AsInteger = 0)",
                 "Game.InterfaceEngine.PostTextInfo('你拔剑出鞘，直指山匪头目。');", "0:3",
                 battle="chief_tactical"),
        sub_node(302, "从寨后小路前往古井村", "头目已败，山寨后的小路通往古井村。",
                 "Game.NM_ChiefBeaten.AsInteger = 1",
                 "Game.InterfaceEngine.PostTextInfo('你绕到寨后，沿着小路向山下走去。');", "0:4"),
        sub_node(303, "返回江湖山道", "回山道或临安客栈补给。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你退回山道。');", "0:2"),
    ],
    images=["img/stronghold.png"], videos=["video/gate.mp4"], bgm="audio/road.wav",
    extra_script_procs=stronghold_procs,
    inhere_body="""\
  if (Game.NM_ChiefBeaten.AsInteger = 0) and (not Game.T_Chief.IsFinished) then
  begin
    if not Game.T_Chief.IsOpened then
      Game.T_Chief.Open;
    Game.InterfaceEngine.SetCurrentTask(Game.T_Chief);
  end;"""
)

well_procs = """
procedure OnWellLook(UserData : Variant);
begin
  if Game.NM_WellInspected.AsInteger = 0 then
  begin
    Game.NM_WellInspected.AsInteger := 1;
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
    Game.InterfaceEngine.PostTextInfo('老者随手折下树枝，教你三式呼吸法。你的气血上限提高了 10 点。');
  end
  else
    Game.InterfaceEngine.PostTextInfo('老者抚须笑道：“剑理不在多，而在专。少侠好生体会。”');
  Game.InterfaceEngine.OpenMenu('menu_elder');
end;

procedure OnElderBandit(UserData : Variant);
begin
  Game.InterfaceEngine.PostTextInfo('老者叹气：“黑风寨那伙人原本也是苦哈哈的流民，被一个会使鬼头刀的恶徒裹挟了。”');
  Game.InterfaceEngine.OpenMenu('menu_elder');
end;

procedure OnElderTemple(UserData : Variant);
begin
  Game.InterfaceEngine.PostTextInfo('老者指向山腰：“荒野破庙里住着个黑袍剑客，脾气古怪，剑法却极高。庙墙上的壁画，据说是他师父留下的。”');
  Game.InterfaceEngine.OpenMenu('menu_elder');
end;
"""

scene_well = interactive_node(
    4, "古井村口",
    ["山寨后方竟藏着一座安静的村落，村口老井旁坐着一位须发皆白的老者。", "井绳在风里轻轻摆动，井口泛着若有若无的凉意。",
     "老者抬眼看你，目光在你腰间长剑上停了一停。"],
    [
        sub_node(401, "与井边老者攀谈", "打开老者子菜单：请教剑法 / 询问山寨 / 打听破庙。",
                 "True", "Game.InterfaceEngine.OpenMenu('menu_elder');", "0:4"),
        sub_node(402, "前往荒野破庙", "你已探过古井，循着老者所指方向前往破庙。",
                 "(Game.NM_ChiefBeaten.AsInteger = 1) and (Game.NM_WellInspected.AsInteger = 1)",
                 "Game.InterfaceEngine.PostTextInfo('你辞别老者，沿着山腰小径向破庙走去。');", "0:5"),
        sub_node(403, "返回黑风寨入口", "回山寨方向。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你沿原路返回山寨入口。');", "0:3"),
    ],
    images=["img/well.png"], bgm="audio/village.wav", menu="menu_well",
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
  Game.InterfaceEngine.OpenMenu('menu_temple');
end;

procedure OnMuralSword(UserData : Variant);
begin
  Game.InterfaceEngine.PostTextInfo('你伸手虚按剑痕，指尖竟感到一丝刺骨寒意。这剑痕里藏着极快的出剑路数。');
  Game.InterfaceEngine.OpenMenu('menu_temple');
end;

procedure OnSwordsmanWin(UserData : Variant);
begin
  Game.NM_SwordDueled.AsInteger := 1;
  Game.NM_Fame.AsInteger := Game.NM_Fame.AsInteger + 25;
  if Game.NM_HP.AsInteger + 20 <= Game.NM_MaxHP.AsInteger then
    Game.NM_HP.AsInteger := Game.NM_HP.AsInteger + 20
  else
    Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;
  Game.InterfaceEngine.PostTextInfo('黑袍剑客收剑入鞘，淡淡道：“好剑法。这庙里的东西，你可以带走了。”');
  Game.InterfaceEngine.PostTextInfo('你得到 25 点江湖声望。');
  if not Game.T_Sword.IsOpened then
    Game.T_Sword.Open;
  if not Game.T_Sword.IsFinished then
    Game.T_Sword.Finish;
  if Game.NM_MuralCopied.AsInteger = 1 then
  begin
    if not Game.T_Secret.IsOpened then
      Game.T_Secret.Open;
    if not Game.T_Secret.IsFinished then
      Game.T_Secret.Finish;
    Game.InterfaceEngine.PostTextInfo('壁画、古井与剑痕的线索终于串成一线。');
  end;
end;

procedure OnSwordsmanLose(UserData : Variant);
begin
  Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;
  Game.NM_Qi.AsInteger := 60;
  Game.InterfaceEngine.PostTextInfo('剑客收剑退开半步：“根基不稳，回去再练。”你调息片刻，气血与内力已复。');
end;

procedure OnSwordsmanFlee(UserData : Variant);
begin
  Game.NM_HP.AsInteger := Game.NM_MaxHP.AsInteger;
  Game.NM_Qi.AsInteger := 60;
  Game.InterfaceEngine.PostTextInfo('你退出破庙，靠在残墙上调匀呼吸。气血与内力已经恢复。');
end;
"""

scene_temple = interactive_node(
    5, "荒野破庙",
    ["破庙的屋顶塌了一角，月光从缺口洒进来，照亮斑驳的神像与满墙壁画。", "庙柱旁倚着一个黑袍剑客，怀里抱着连鞘长剑，闭目养神。",
     "东侧墙壁上，有一幅被香火熏黑的剑客壁画。"],
    [
        sub_node(501, "向黑袍剑客讨教", "快速推演模式：选择稳健 / 强攻 / 搏命，一次推演整场胜负。",
                 "Game.NM_SwordDueled.AsInteger = 0",
                 "Game.InterfaceEngine.PostTextInfo('黑袍剑客睁开眼，缓缓起身：“请。”');", "0:5",
                 battle="swordsman_quick"),
        sub_node(502, "离开破庙，前往终章", "剑客已败、壁画已参透，你转身离开破庙。",
                 "(Game.NM_SwordDueled.AsInteger = 1) and (Game.NM_MuralCopied.AsInteger = 1)",
                 "Game.InterfaceEngine.PostTextInfo('你最后看了一眼破庙，大步走入门外的晨光里。');", "0:6"),
        sub_node(503, "返回古井村口", "沿小径回到古井村。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你退出破庙，沿山径向古井村走去。');", "0:4"),
    ],
    images=["img/temple.png", "img/temple_mural.png"], videos=["video/sword_shadow.mp4"],
    bgm="audio/temple.wav", menu="menu_temple",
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
  Node.OriginText.Add('你自临安客栈一路行来，斩小贼、闯山寨、探古井、问剑破庙。');
  Node.OriginText.Add('江湖声望：' + NMVarToStr(Game.NM_Fame.AsInteger) + '。');
  if Game.NM_MuralCopied.AsInteger = 1 then
    Node.OriginText.Add('古庙壁画上的剑意，已化作你剑下的清风。');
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
    "id": 6,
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
        sub_node(601, "回顾江湖路", "细数这一路斩妖除魔、结交豪杰的江湖声名。",
                 "True",
                 """Game.InterfaceEngine.PostTextInfo('你想起临安客栈的灯火、山道上的刀光、古井里的微光，还有破庙中那一剑。');
Game.InterfaceEngine.PostTextInfo('江湖声望：' + NMVarToStr(Game.NM_Fame.AsInteger) + '。');""", "0:6"),
        sub_node(602, "山高水长，再行一程", "江湖故事暂告一段落，可以继续探索或重新启程。",
                 "True", "Game.InterfaceEngine.PostTextInfo('你迎着朝阳迈出一步，山风卷起衣角。');", "0:6"),
    ],
}

root = {
    "id": 0,
    "class": "Root",
    "text": "Root",
    "entry": "0:1",
    "children": [scene_inn, scene_road, scene_stronghold, scene_well, scene_temple, scene_finale],
}

# ---------------------------------------------------------------- menus -----

menus = [
    {
        "id": "menu_inn",
        "title": "客栈见闻",
        "subtitle": "大堂灯火昏黄，店小二正用抹布擦着柜台。可以反复选择，了解传闻或补充行囊。",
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
        "subtitle": "老井、老者与井底幽光。选择一项行动，子菜单会继续弹出。",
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
             "icon": "⚔", "action": "callback", "callback": "OnElderSword", "value": "sword"},
            {"id": "elder_bandit", "text": "询问山寨来历", "detail": "了解黑风寨与山匪头目的过去。",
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
        "subtitle": "月光落在壁画与剑痕上。可以从容调查，也可以向剑客讨教。",
        "items": [
            {"id": "mural_study", "text": "调查壁画", "detail": "拂去灰尘，参悟壁画上的剑意（可反复查看）。",
             "icon": "🖼", "action": "callback", "callback": "OnMuralStudy", "value": "mural"},
            {"id": "mural_sword", "text": "观摩剑痕", "detail": "仔细查看庙柱上的剑痕。",
             "icon": "🗡", "action": "callback", "callback": "OnMuralSword", "value": "sword"},
            {"id": "temple_fight", "text": "向黑袍剑客讨教", "detail": "快速推演战斗：一次选择策略，自动演完全场。",
             "icon": "🥋", "action": "battle", "battle": "swordsman_quick", "sound": "sword"},
            {"id": "temple_leave", "text": "离开破庙", "detail": "关闭破庙探索子菜单。",
             "icon": "↩", "action": "close"},
        ],
    },
]

# -------------------------------------------------------------- battles -----

PLAYER = {"name": "少侠", "title": "初入江湖", "icon": "img/hero.png",
          "hp": 100, "atk": 18, "def": 8, "qi": 60, "speed": 12, "crit": 12}

battles = [
    {
        "id": "bandit_duel", "title": "山道截杀 · 拦路小贼", "mode": "duel",
        "description": "回合对决：出剑、绝招、守势、调息、撤退。对手血量见底时会退步调息。",
        "intro": "小贼横刀喝道：“此山是我开！留下买路财！”",
        "seed": 20261228, "maxRounds": 30, "allowFlee": True,
        "winCallback": "OnBanditWin", "loseCallback": "OnBanditLose", "fleeCallback": "OnBanditFlee",
        "texts": {"win": "小贼被打得跪地求饶。", "lose": "你被小贼逼退，跌回山道口。", "flee": "你抽身退出了战斗。"},
        "player": PLAYER,
        "enemy": {"name": "拦路小贼", "title": "山道毛贼", "icon": "img/bandit.png",
                  "hp": 58, "atk": 11, "def": 4, "qi": 20, "speed": 8, "crit": 6},
    },
    {
        "id": "chief_tactical", "title": "黑风寨 · 山匪头目", "mode": "tactical",
        "description": "见招拆招：每回合观察对手意图——蓄力用破招、重击用格挡、扰心或守势用抢攻、拿不准可养气。",
        "intro": "山匪头目把鬼头刀往地上一顿：“又一个不知死活的少侠！”",
        "seed": 20261229, "maxRounds": 30, "allowFlee": True,
        "winCallback": "OnChiefWin", "loseCallback": "OnChiefLose", "fleeCallback": "OnChiefFlee",
        "texts": {"win": "山匪头目掷刀认输。", "lose": "你不敌头目，退下山道。", "flee": "你虚晃一剑退出寨门。"},
        "player": PLAYER,
        "enemy": {"name": "山匪头目", "title": "黑风寨寨主", "icon": "img/chief.png",
                  "hp": 86, "atk": 17, "def": 8, "qi": 40, "speed": 11, "crit": 10},
    },
    {
        "id": "swordsman_quick", "title": "破庙问剑 · 黑袍剑客", "mode": "quick",
        "description": "快速推演：选择稳健 / 强攻 / 搏命，一瞬之间推演整场战斗全过程。",
        "intro": "黑袍剑客缓缓拔剑，月光在剑脊上流转。",
        "seed": 20261230, "maxRounds": 30, "allowFlee": True,
        "winCallback": "OnSwordsmanWin", "loseCallback": "OnSwordsmanLose", "fleeCallback": "OnSwordsmanFlee",
        "texts": {"win": "黑袍剑客收剑入鞘。", "lose": "剑客收剑退开半步。", "flee": "你退出破庙，临风调息。"},
        "player": PLAYER,
        "enemy": {"name": "黑袍剑客", "title": "破庙守剑人", "icon": "img/swordsman.png",
                  "hp": 82, "atk": 16, "def": 8, "qi": 50, "speed": 14, "crit": 12},
    },
]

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
        task(1, "T_Wander", "初入江湖", "在临安客栈向店小二打听山道上的传闻。"),
        task(2, "T_Bandit", "铲除山道小贼", "前往江湖山道，用回合对决击败拦路小贼。"),
        task(3, "T_Chief", "挑战黑风寨头目", "闯入黑风寨，用见招拆招击败山匪头目。"),
        task(4, "T_Well", "探访古井村", "进入古井村口，在子菜单中探头望井，查明幽光来历。"),
        task(5, "T_Sword", "破庙问剑", "在荒野破庙向黑袍剑客讨教，用快速推演赢下切磋。"),
        task(6, "T_Secret", "揭开古庙隐秘", "调查破庙壁画并观摩剑痕，参透古井与剑客的关联。"),
        task(7, "T_End", "名动江湖", "带着一身侠名抵达终章，回望这段江湖路。"),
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
num("NM_BanditBeaten", "隐藏.小贼已败", "", 0)
num("NM_ChiefBeaten", "隐藏.头目已败", "", 0)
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
            "踏入临安客栈，打听江湖传闻，沿山道闯黑风寨、探古井村、问剑破庙，最终名动江湖。",
            "本作演示 zContextEngine 富交互扩展：节点多图/视频、背景音乐与音效、屏幕弹出式子菜单、双方对抗且多模式战斗仿真（回合对决 / 见招拆招 / 快速推演）。",
            "全部剧情与战斗数值由 v2 文本数据与 PascalScript 驱动；同一份工程可在 LCL 运行端与手机 Web 端游玩。",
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
print("wrote", OUT, os.path.getsize(OUT), "bytes")