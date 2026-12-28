# -*- coding: utf-8 -*-
"""v3 rework: enforce <=5/6 choices, clear questions, timeout defaults, realtime battles."""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
PROJECT = os.path.join(ROOT, "project.json")
USES = "uses Bytecode, DataFrameEngine, ContextEngine, CoreClasses, System, Game, Variants;"


def mk_script(procs):
    lines = [USES, "", "// 内置小游戏模板脚本（v3 单题一菜单 / 限时默认）", "var",
             "  Node : TContextEngineInteractiveNode;", "",
             "procedure Loaded;", "begin", "  Node := TContextEngineInteractiveNode(Instance.Data);", "end;", "",
             "procedure OutHere;", "begin", "end;", "", "procedure OnDestroy;", "begin", "end;", ""]
    lines += [l.rstrip().replace("✔ ", "").replace("✘ ", "") for l in procs.strip("\n").splitlines()]
    lines += ["", "procedure Progress(deltaTime : Double);", "begin", "end;"]
    return {"active": True, "style": "pascal", "code": lines}


def opt(mid, text, detail=None, action="callback", callback=None, value=None, sound="click", **extra):
    it = {"id": mid, "text": text, "action": action}
    if detail:
        it["detail"] = detail
    if callback:
        it["callback"] = callback
    if value is not None:
        it["value"] = value
    if sound:
        it["sound"] = sound
    it.update(extra)
    return it


def qmenu(mid, title, subtitle, items, default, timeout, image=None, video=None, sound=None,
          compact=True, flavor_sound="click"):
    m = {"id": mid, "title": title, "subtitle": subtitle,
         "defaultId": default, "timeoutSeconds": timeout, "compact": compact, "items": items}
    if image:
        m["questionImage"] = image
    if video:
        m["questionVideo"] = video
    if sound:
        m["questionSound"] = sound
    for it in m["items"]:
        it.setdefault("sound", flavor_sound)
        if it.get("action") == "callback" and not it.get("callback"):
            if mid.endswith("_row"):
                it["callback"] = "OnPickRow"
            elif mid.endswith("_col"):
                it["callback"] = "OnPickCol"
            else:
                it["callback"] = "OnMenuClick"
    return m


def build_menus():
    menus = []

    # 点数字：5 题，每题 5 个数字按钮，默认 5，15 秒
    targets = ["7", "3", "9", "1", "5"]
    imgs = ["img/inn.png", "img/well_glow.png", "img/stronghold.png", "img/temple.png", "img/finale.png"]
    for i, t in enumerate(targets, 1):
        menus.append(qmenu(
            f"menu_mg_clicknum_q{i}",
            f"客栈点灯 · 第 {i}/5 题：请点数字 {t}",
            f"题目：掌柜让你点亮写着「{t}」的那盏灯。从下方 5 个数字按钮中选一个；15 秒未选自动默认选 5。",
            [opt(str(v), str(v), value=str(v), sound="click") for v in (1, 3, 5, 7, 9)],
            "5", 15, image=imgs[i - 1], sound="audio/click.wav"))

    # 数字心算：4 题，4 个答案按钮
    math_qs = [
        ("3 + 4 = ?", [5, 6, 7, 8], "5"),
        ("15 - 6 = ?", [7, 8, 9, 10], "7"),
        ("3 × 4 = ?", [9, 12, 15, 18], "9"),
        ("9 + 5 = ?", [11, 13, 14, 16], "11"),
    ]
    for i, (qtxt, opts, dft) in enumerate(math_qs, 1):
        menus.append(qmenu(
            f"menu_mg_math_q{i}",
            f"掌柜算账 · 第 {i}/4 题：{qtxt}",
            f"题目：{qtxt} 从下方 4 个答案按钮中选出正确结果；15 秒未选自动默认选 {dft}。",
            [opt(str(v), f"答案：{v}", value=str(v), sound="coin") for v in opts],
            dft, 15, image="img/inn.png", sound="audio/coin.wav"))

    # 猜数字：3 次机会，答案按钮 3/5/7/9，默认 5
    for i in range(1, 4):
        menus.append(qmenu(
            f"menu_mg_guess_q{i}",
            f"寨门暗号 · 第 {i}/3 次机会：猜数字",
            "题目：守寨人心里想的数字是 3、5、7、9 中的哪一个？请点一个答案按钮，猜错会提示大了或小了；15 秒未选自动默认选 5。",
            [opt(str(v), f"答案：{v}", value=str(v), sound="guard") for v in (3, 5, 7, 9)],
            "5", 15, image="img/stronghold.png", sound="audio/guard.wav"))

    # 猜谜：3 则，4 个选项 A/B/C/D，默认 D
    riddles = [
        ("什么东西越洗越脏？", [("A", "水"), ("B", "毛巾"), ("C", "锅"), ("D", "镜子")]),
        ("一加一（打一字）？", [("A", "二"), ("B", "王"), ("C", "十"), ("D", "三")]),
        ("什么动物走路像人？", [("A", "猴子"), ("B", "企鹅"), ("C", "熊"), ("D", "狗")]),
    ]
    for i, (qtxt, opts) in enumerate(riddles, 1):
        menus.append(qmenu(
            f"menu_mg_riddle_q{i}",
            f"古井灯谜 · 第 {i}/3 则：{qtxt}",
            f"题目：{qtxt} 从 A/B/C/D 四个谜底按钮中选一个；15 秒未选自动默认选 D。",
            [opt(k, f"{k} · {v}", value=k, sound="well") for k, v in opts],
            "D", 15, image="img/well_glow.png", sound="audio/well.wav"))

    # 井字棋：两步选行、选列，各 3 个按钮
    menus.append(qmenu(
        "menu_mg_tictactoe_row",
        "老槐对弈 · 第 1 步：选行",
        "题目：你执 X 先手、AI 执 O，先选棋盘行（1 顶 / 2 中 / 3 底），下一步再选列；15 秒未选自动默认选 1。",
        [opt("1", "第 1 行（顶）", value="1", sound="click"),
         opt("2", "第 2 行（中）", value="2", sound="click"),
         opt("3", "第 3 行（底）", value="3", sound="click")],
        "1", 15, image="img/well.png", sound="audio/well.wav"))
    menus.append(qmenu(
        "menu_mg_tictactoe_col",
        "老槐对弈 · 第 2 步：选列",
        "题目：再选棋盘列（1 左 / 2 中 / 3 右），系统会在交叉格为你落子；15 秒未选自动默认选 1。",
        [opt("1", "第 1 列（左）", value="1", sound="click"),
         opt("2", "第 2 列（中）", value="2", sound="click"),
         opt("3", "第 3 列（右）", value="3", sound="click")],
        "1", 15, image="img/well.png", sound="audio/well.wav"))

    # 打地鼠：6 锤，3 个洞口，默认 A，10 秒
    holes = ["B", "A", "C", "C", "A", "B"]
    for i, hole in enumerate(holes, 1):
        menus.append(qmenu(
            f"menu_mg_whack_q{i}",
            f"菜地护粮 · 第 {i}/6 锤：地鼠在 {hole} 号洞",
            f"题目：地鼠从 {hole} 号洞口冒头，请点击对应洞口按钮；10 秒未选自动默认选 A。",
            [opt("A", "洞口 A", value="A", sound="click"),
             opt("B", "洞口 B", value="B", sound="click"),
             opt("C", "洞口 C", value="C", sound="click")],
            "A", 10, image="img/road.png", sound="audio/road.wav"))

    # 石头剪刀布：3 局，3 个按钮，默认 rock
    for i in range(1, 4):
        menus.append(qmenu(
            f"menu_mg_rps_q{i}",
            f"客栈酒令 · 第 {i}/3 局：请出拳",
            "题目：从石头 / 剪刀 / 布中选一个出拳（对手已暗定，开牌见分晓）；15 秒未选自动默认出石头。",
            [opt("rock", "✊ 石头", value="rock", sound="coin"),
             opt("scissors", "✌ 剪刀", value="scissors", sound="coin"),
             opt("paper", "✋ 布", value="paper", sound="coin")],
            "rock", 15, image="img/inn.png", sound="audio/coin.wav"))
    return menus


def script_clicknum():
    return mk_script(r"""
function TargetOf(Rd : Integer) : string;
begin
  case Rd of
    1: Result := '7';
    2: Result := '3';
    3: Result := '9';
    4: Result := '1';
    5: Result := '5';
  else
    Result := '5';
  end;
end;

function MenuOf(Rd : Integer) : string;
begin
  Result := 'menu_mg_clicknum_q' + IntToStr(Rd);
end;

procedure StartGame;
begin
  UVSet(Node.UserVariants, 'rd', 1);
  UVSet(Node.UserVariants, 'sc', 0);
  Game.InterfaceEngine.PostTextInfo('【客栈点灯】第 1 题：请在弹出菜单里点击数字 ' + TargetOf(1) + '。');
  Game.InterfaceEngine.OpenMenu(MenuOf(1));
end;

procedure InHere;
begin
  StartGame;
end;

procedure OnMenuClick(UserData : Variant);
var
  rd, sc : Integer;
  pick, target : string;
begin
  rd := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'rd')));
  sc := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'sc')));
  pick := NMVarToStr(UserData);
  target := TargetOf(rd);
  if pick = target then
  begin
    sc := sc + 1;
    Game.InterfaceEngine.PostTextInfo('✔ 第 ' + IntToStr(rd) + ' 题答对：目标 ' + target + '，当前得分 ' + IntToStr(sc) + '。');
  end
  else
    Game.InterfaceEngine.PostTextInfo('✘ 第 ' + IntToStr(rd) + ' 题你点了 ' + pick + '，正确答案是 ' + target + '，当前得分 ' + IntToStr(sc) + '。');
  UVSet(Node.UserVariants, 'sc', sc);
  if rd >= 5 then
  begin
    UVSet(Node.UserVariants, 'rd', 0);
    Game.InterfaceEngine.PostTextInfo('【客栈点灯】5 题结束，最终得分 ' + IntToStr(sc) + ' / 5。');
  end
  else
  begin
    rd := rd + 1;
    UVSet(Node.UserVariants, 'rd', rd);
    Game.InterfaceEngine.PostTextInfo('第 ' + IntToStr(rd) + ' 题：请在弹出菜单里点击数字 ' + TargetOf(rd) + '。');
    Game.InterfaceEngine.OpenMenu(MenuOf(rd));
  end;
end;
""")


def script_math():
    return mk_script(r"""
function AnswerOf(Rd : Integer) : Integer;
begin
  case Rd of
    1: Result := 7;
    2: Result := 9;
    3: Result := 12;
    4: Result := 14;
  else
    Result := 0;
  end;
end;

function QuestionOf(Rd : Integer) : string;
begin
  case Rd of
    1: Result := '3 + 4 = ?';
    2: Result := '15 - 6 = ?';
    3: Result := '3 × 4 = ?';
    4: Result := '9 + 5 = ?';
  else
    Result := '';
  end;
end;

function MenuOf(Rd : Integer) : string;
begin
  Result := 'menu_mg_math_q' + IntToStr(Rd);
end;

procedure StartGame;
begin
  UVSet(Node.UserVariants, 'rd', 1);
  UVSet(Node.UserVariants, 'sc', 0);
  Game.InterfaceEngine.PostTextInfo('【掌柜算账】第 1 题：' + QuestionOf(1) + ' 请在弹出菜单里选择答案。');
  Game.InterfaceEngine.OpenMenu(MenuOf(1));
end;

procedure InHere;
begin
  StartGame;
end;

procedure OnMenuClick(UserData : Variant);
var
  rd, sc, pick, ans : Integer;
begin
  rd := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'rd')));
  sc := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'sc')));
  pick := StrToInt(NMVarToStr(UserData));
  ans := AnswerOf(rd);
  if pick = ans then
  begin
    sc := sc + 1;
    Game.InterfaceEngine.PostTextInfo('✔ 第 ' + IntToStr(rd) + ' 题答对：' + QuestionOf(rd) + ' 答案 ' + IntToStr(ans) + '。');
  end
  else
    Game.InterfaceEngine.PostTextInfo('✘ 第 ' + IntToStr(rd) + ' 题你选了 ' + IntToStr(pick) + '，正确答案是 ' + IntToStr(ans) + '。');
  UVSet(Node.UserVariants, 'sc', sc);
  if rd >= 4 then
  begin
    UVSet(Node.UserVariants, 'rd', 0);
    Game.InterfaceEngine.PostTextInfo('【掌柜算账】4 题结束，最终得分 ' + IntToStr(sc) + ' / 4。');
  end
  else
  begin
    rd := rd + 1;
    UVSet(Node.UserVariants, 'rd', rd);
    Game.InterfaceEngine.PostTextInfo('第 ' + IntToStr(rd) + ' 题：' + QuestionOf(rd) + ' 请在弹出菜单里选择答案。');
    Game.InterfaceEngine.OpenMenu(MenuOf(rd));
  end;
end;
""")


def script_guess():
    return mk_script(r"""
function MenuOf(N : Integer) : string;
begin
  Result := 'menu_mg_guess_q' + IntToStr(N);
end;

procedure StartGame;
begin
  UVSet(Node.UserVariants, 'used', 0);
  Game.InterfaceEngine.PostTextInfo('【寨门暗号】题目：我心里想的是 3、5、7、9 中的哪一个？第 1 次机会，请点答案按钮。');
  Game.InterfaceEngine.OpenMenu(MenuOf(1));
end;

procedure InHere;
begin
  StartGame;
end;

procedure OnMenuClick(UserData : Variant);
var
  used, guess : Integer;
begin
  used := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'used')));
  guess := StrToInt(NMVarToStr(UserData));
  used := used + 1;
  UVSet(Node.UserVariants, 'used', used);
  if guess = 7 then
  begin
    Game.InterfaceEngine.PostTextInfo('✔ 猜中了！暗号就是 7，你用了 ' + IntToStr(used) + ' 次机会。');
    Exit;
  end;
  if used >= 3 then
  begin
    Game.InterfaceEngine.PostTextInfo('✘ 3 次机会用完了，正确答案是 7。');
    Exit;
  end;
  if guess < 7 then
    Game.InterfaceEngine.PostTextInfo('第 ' + IntToStr(used) + ' 次猜 ' + IntToStr(guess) + '：小了。还有 ' + IntToStr(3 - used) + ' 次机会。')
  else
    Game.InterfaceEngine.PostTextInfo('第 ' + IntToStr(used) + ' 次猜 ' + IntToStr(guess) + '：大了。还有 ' + IntToStr(3 - used) + ' 次机会。');
  Game.InterfaceEngine.OpenMenu(MenuOf(used + 1));
end;
""")


def script_riddle():
    return mk_script(r"""
function AnswerOf(Rd : Integer) : string;
begin
  case Rd of
    1: Result := 'A';
    2: Result := 'B';
    3: Result := 'B';
  else
    Result := 'A';
  end;
end;

function RiddleOf(Rd : Integer) : string;
begin
  case Rd of
    1: Result := '什么东西越洗越脏？ A. 水  B. 毛巾  C. 锅  D. 镜子';
    2: Result := '一加一（打一字）？ A. 二  B. 王  C. 十  D. 三';
    3: Result := '什么动物走路像人？ A. 猴子  B. 企鹅  C. 熊  D. 狗';
  else
    Result := '';
  end;
end;

function ExplainOf(Rd : Integer) : string;
begin
  case Rd of
    1: Result := '答案是 A：水越洗越脏。';
    2: Result := '答案是 B：王（一加一）。';
    3: Result := '答案是 B：企鹅。';
  else
    Result := '';
  end;
end;

function MenuOf(Rd : Integer) : string;
begin
  Result := 'menu_mg_riddle_q' + IntToStr(Rd);
end;

procedure StartGame;
begin
  UVSet(Node.UserVariants, 'rd', 1);
  UVSet(Node.UserVariants, 'sc', 0);
  Game.InterfaceEngine.PostTextInfo('【古井灯谜】第 1 则：' + RiddleOf(1));
  Game.InterfaceEngine.OpenMenu(MenuOf(1));
end;

procedure InHere;
begin
  StartGame;
end;

procedure OnMenuClick(UserData : Variant);
var
  rd, sc : Integer;
  pick : string;
begin
  rd := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'rd')));
  sc := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'sc')));
  pick := NMVarToStr(UserData);
  if pick = AnswerOf(rd) then
  begin
    sc := sc + 1;
    Game.InterfaceEngine.PostTextInfo('✔ 答对了！' + ExplainOf(rd));
  end
  else
    Game.InterfaceEngine.PostTextInfo('✘ 答错了。' + ExplainOf(rd));
  UVSet(Node.UserVariants, 'sc', sc);
  if rd >= 3 then
  begin
    UVSet(Node.UserVariants, 'rd', 0);
    Game.InterfaceEngine.PostTextInfo('【古井灯谜】3 则灯谜结束，最终得分 ' + IntToStr(sc) + ' / 3。');
  end
  else
  begin
    rd := rd + 1;
    UVSet(Node.UserVariants, 'rd', rd);
    Game.InterfaceEngine.PostTextInfo('第 ' + IntToStr(rd) + ' 则：' + RiddleOf(rd));
    Game.InterfaceEngine.OpenMenu(MenuOf(rd));
  end;
end;
""")


def script_tictactoe():
    return mk_script(r"""
function Cell(Pos : Integer) : string;
begin
  Result := NMVarToStr(UVGet(Node.UserVariants, 'c' + IntToStr(Pos)));
end;

procedure PutCell(Pos : Integer; Mark : string);
begin
  UVSet(Node.UserVariants, 'c' + IntToStr(Pos), Mark);
end;

function BoardText : string;
begin
  Result := '[' + Cell(1) + '|' + Cell(2) + '|' + Cell(3) + '] [' + Cell(4) + '|' + Cell(5) + '|' + Cell(6) + '] [' + Cell(7) + '|' + Cell(8) + '|' + Cell(9) + ']';
end;

function Winner(Mark : string) : Boolean;
begin
  Result := False;
  if (Cell(1) = Mark) and (Cell(2) = Mark) and (Cell(3) = Mark) then begin Result := True; Exit; end;
  if (Cell(4) = Mark) and (Cell(5) = Mark) and (Cell(6) = Mark) then begin Result := True; Exit; end;
  if (Cell(7) = Mark) and (Cell(8) = Mark) and (Cell(9) = Mark) then begin Result := True; Exit; end;
  if (Cell(1) = Mark) and (Cell(4) = Mark) and (Cell(7) = Mark) then begin Result := True; Exit; end;
  if (Cell(2) = Mark) and (Cell(5) = Mark) and (Cell(8) = Mark) then begin Result := True; Exit; end;
  if (Cell(3) = Mark) and (Cell(6) = Mark) and (Cell(9) = Mark) then begin Result := True; Exit; end;
  if (Cell(1) = Mark) and (Cell(5) = Mark) and (Cell(9) = Mark) then begin Result := True; Exit; end;
  if (Cell(3) = Mark) and (Cell(5) = Mark) and (Cell(7) = Mark) then begin Result := True; Exit; end;
end;

function BoardFull : Boolean;
var
  i : Integer;
begin
  Result := True;
  for i := 1 to 9 do
    if Cell(i) = '.' then
    begin
      Result := False;
      Exit;
    end;
end;

function AIPick : Integer;
begin
  Result := 0;
  if Cell(5) = '.' then begin Result := 5; Exit; end;
  if Cell(1) = '.' then begin Result := 1; Exit; end;
  if Cell(3) = '.' then begin Result := 3; Exit; end;
  if Cell(7) = '.' then begin Result := 7; Exit; end;
  if Cell(9) = '.' then begin Result := 9; Exit; end;
  if Cell(2) = '.' then begin Result := 2; Exit; end;
  if Cell(4) = '.' then begin Result := 4; Exit; end;
  if Cell(6) = '.' then begin Result := 6; Exit; end;
  if Cell(8) = '.' then begin Result := 8; Exit; end;
end;

function RowMenu : string;
begin
  Result := 'menu_mg_tictactoe_row';
end;

function ColMenu : string;
begin
  Result := 'menu_mg_tictactoe_col';
end;

procedure NewGame;
var
  i : Integer;
begin
  for i := 1 to 9 do PutCell(i, '.');
  UVSet(Node.UserVariants, 'rowsel', 0);
  Game.InterfaceEngine.PostTextInfo('【老槐对弈】你执 X 先手，AI 执 O。棋盘：' + BoardText + '。请先在弹出菜单里选行，再选列。');
  Game.InterfaceEngine.OpenMenu(RowMenu);
end;

procedure InHere;
begin
  NewGame;
end;

procedure OnPickRow(UserData : Variant);
var
  row : Integer;
begin
  row := StrToInt(NMVarToStr(UserData));
  UVSet(Node.UserVariants, 'rowsel', row);
  Game.InterfaceEngine.PostTextInfo('已选第 ' + IntToStr(row) + ' 行，请在弹出菜单里选列（1 左 / 2 中 / 3 右）。');
  Game.InterfaceEngine.OpenMenu(ColMenu);
end;

procedure OnPickCol(UserData : Variant);
var
  row, col, pos, ai : Integer;
begin
  row := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'rowsel')));
  if row < 1 then row := 1;
  col := StrToInt(NMVarToStr(UserData));
  if col < 1 then col := 1;
  pos := (row - 1) * 3 + col;
  if Cell(pos) <> '.' then
  begin
    Game.InterfaceEngine.PostTextInfo('第 ' + IntToStr(pos) + ' 格已有棋子，请重新选行再选列。');
    Game.InterfaceEngine.OpenMenu(RowMenu);
    Exit;
  end;
  PutCell(pos, 'X');
  if Winner('X') then
  begin
    Game.InterfaceEngine.PostTextInfo('【老槐对弈】你赢了！棋盘：' + BoardText + '。');
    Exit;
  end;
  if BoardFull then
  begin
    Game.InterfaceEngine.PostTextInfo('【老槐对弈】平局！棋盘：' + BoardText + '。');
    Exit;
  end;
  ai := AIPick;
  if ai > 0 then PutCell(ai, 'O');
  if Winner('O') then
  begin
    Game.InterfaceEngine.PostTextInfo('【老槐对弈】AI 赢了。棋盘：' + BoardText + '。');
    Exit;
  end;
  if BoardFull then
  begin
    Game.InterfaceEngine.PostTextInfo('【老槐对弈】平局！棋盘：' + BoardText + '。');
    Exit;
  end;
  Game.InterfaceEngine.PostTextInfo('棋盘：' + BoardText + '。AI 已落子，轮到你：先选行。');
  Game.InterfaceEngine.OpenMenu(RowMenu);
end;
""")


def script_whack():
    return mk_script(r"""
function HoleOf(Rd : Integer) : string;
begin
  case Rd of
    1: Result := 'B';
    2: Result := 'A';
    3: Result := 'C';
    4: Result := 'C';
    5: Result := 'A';
    6: Result := 'B';
  else
    Result := 'A';
  end;
end;

function MenuOf(Rd : Integer) : string;
begin
  Result := 'menu_mg_whack_q' + IntToStr(Rd);
end;

procedure StartGame;
begin
  UVSet(Node.UserVariants, 'rd', 1);
  UVSet(Node.UserVariants, 'sc', 0);
  Game.InterfaceEngine.PostTextInfo('【菜地护粮】第 1 锤：地鼠在 ' + HoleOf(1) + ' 号洞口，请在弹出菜单里点对应洞口。');
  Game.InterfaceEngine.OpenMenu(MenuOf(1));
end;

procedure InHere;
begin
  StartGame;
end;

procedure OnMenuClick(UserData : Variant);
var
  rd, sc : Integer;
  pick, hole : string;
begin
  rd := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'rd')));
  sc := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'sc')));
  pick := NMVarToStr(UserData);
  hole := HoleOf(rd);
  if pick = hole then
  begin
    sc := sc + 1;
    Game.InterfaceEngine.PostTextInfo('✔ 第 ' + IntToStr(rd) + ' 锤打中！地鼠在 ' + hole + ' 号洞口，当前得分 ' + IntToStr(sc) + '。');
  end
  else
    Game.InterfaceEngine.PostTextInfo('✘ 第 ' + IntToStr(rd) + ' 锤扑空！地鼠在 ' + hole + ' 号洞口，你点了 ' + pick + '，当前得分 ' + IntToStr(sc) + '。');
  UVSet(Node.UserVariants, 'sc', sc);
  if rd >= 6 then
  begin
    UVSet(Node.UserVariants, 'rd', 0);
    Game.InterfaceEngine.PostTextInfo('【菜地护粮】6 锤结束，最终得分 ' + IntToStr(sc) + ' / 6。');
  end
  else
  begin
    rd := rd + 1;
    UVSet(Node.UserVariants, 'rd', rd);
    Game.InterfaceEngine.PostTextInfo('第 ' + IntToStr(rd) + ' 锤：地鼠在 ' + HoleOf(rd) + ' 号洞口，请在弹出菜单里点对应洞口。');
    Game.InterfaceEngine.OpenMenu(MenuOf(rd));
  end;
end;
""")


def script_rps():
    return mk_script(r"""
function OppOf(Rd : Integer) : string;
begin
  case Rd of
    1: Result := 'rock';
    2: Result := 'paper';
    3: Result := 'scissors';
  else
    Result := 'rock';
  end;
end;

function NameOf(Key : string) : string;
begin
  if Key = 'rock' then Result := '石头'
  else if Key = 'scissors' then Result := '剪刀'
  else Result := '布';
end;

function MenuOf(Rd : Integer) : string;
begin
  Result := 'menu_mg_rps_q' + IntToStr(Rd);
end;

procedure StartGame;
begin
  UVSet(Node.UserVariants, 'rd', 1);
  UVSet(Node.UserVariants, 'win', 0);
  UVSet(Node.UserVariants, 'lose', 0);
  Game.InterfaceEngine.PostTextInfo('【客栈酒令】第 1 局开始，三局两胜。请在弹出菜单里选择你的出拳。');
  Game.InterfaceEngine.OpenMenu(MenuOf(1));
end;

procedure InHere;
begin
  StartGame;
end;

procedure OnMenuClick(UserData : Variant);
var
  rd, wins, loses : Integer;
  pick, opp : string;
begin
  rd := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'rd')));
  wins := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'win')));
  loses := StrToInt(NMVarToStr(UVGet(Node.UserVariants, 'lose')));
  pick := NMVarToStr(UserData);
  opp := OppOf(rd);
  if pick = opp then
    Game.InterfaceEngine.PostTextInfo('平局：你出 ' + NameOf(pick) + '，对手也出 ' + NameOf(opp) + '。')
  else if ((pick = 'rock') and (opp = 'scissors')) or ((pick = 'scissors') and (opp = 'paper')) or ((pick = 'paper') and (opp = 'rock')) then
  begin
    wins := wins + 1;
    Game.InterfaceEngine.PostTextInfo('✔ 你赢了本局：' + NameOf(pick) + ' 胜 ' + NameOf(opp) + '。');
  end
  else
  begin
    loses := loses + 1;
    Game.InterfaceEngine.PostTextInfo('✘ 你输了本局：' + NameOf(pick) + ' 负于 ' + NameOf(opp) + '。');
  end;
  UVSet(Node.UserVariants, 'win', wins);
  UVSet(Node.UserVariants, 'lose', loses);
  if (wins >= 2) or (loses >= 2) or (rd >= 3) then
  begin
    UVSet(Node.UserVariants, 'rd', 0);
    if wins > loses then
      Game.InterfaceEngine.PostTextInfo('【客栈酒令】三局两胜，你以 ' + IntToStr(wins) + ' : ' + IntToStr(loses) + ' 获胜！')
    else if loses > wins then
      Game.InterfaceEngine.PostTextInfo('【客栈酒令】三局两胜，你以 ' + IntToStr(wins) + ' : ' + IntToStr(loses) + ' 落败。')
    else
      Game.InterfaceEngine.PostTextInfo('【客栈酒令】三局战平 ' + IntToStr(wins) + ' : ' + IntToStr(loses) + '。');
  end
  else
  begin
    rd := rd + 1;
    UVSet(Node.UserVariants, 'rd', rd);
    Game.InterfaceEngine.PostTextInfo('第 ' + IntToStr(rd) + ' 局开始，请在弹出菜单里选择你的出拳。');
    Game.InterfaceEngine.OpenMenu(MenuOf(rd));
  end;
end;
""")


def main():
    with open(PROJECT, encoding="utf-8-sig") as f:
        p = json.load(f)

    # Keep the 4 interactive menus, replace all mini-game menus with per-question menus.
    interactive = [m for m in p["menus"] if not m["id"].startswith("menu_mg_")]
    p["menus"] = interactive + build_menus()

    # Scene1 -> 5 actions: remove clicknum action; add jump item inside inn menu (menu_inn = 6 top limit)
    root = p["root"]
    n1 = root["children"][0]
    n1["children"] = [c for c in n1["children"] if c["id"] != 105]
    menu_inn = next(m for m in p["menus"] if m["id"] == "menu_inn")
    menu_inn["subtitle"] = "大堂灯火昏黄，店小二正用抹布擦着柜台。选择一项了解传闻、补充行囊或玩客栈小游戏；最多 6 个选项。"
    if not any(it.get("id") == "inn_clicknum" for it in menu_inn["items"]):
        menu_inn["items"].insert(-1, {
            "id": "inn_clicknum", "text": "帮掌柜迎客点灯 · 点数字（小游戏）",
            "detail": "进入限时小游戏模板：5 题，每题 5 个数字按钮，15 秒未选自动默认，60 秒总时限自动返回。",
            "icon": "🏮", "action": "jump", "jump": "0:14", "sound": "click"
        })

    # Scene5 -> 5 actions: remove redundant 501 (menu_well already has elder entry)
    n5 = root["children"][4]
    n5["children"] = [c for c in n5["children"] if c["id"] != 501]
    menu_well = next(m for m in p["menus"] if m["id"] == "menu_well")
    menu_well["subtitle"] = "老井、老者与井底幽光。选择一项行动或向井边老者行礼（会打开下一级子菜单）；灯谜、棋局和打田鼠在下方行动里。"

    # Mini-game nodes: per-question first menu + 60s hard timeout
    mg_map = {
        14: ("menu_mg_clicknum_q1", 1, script_clicknum(), "客栈点灯"),
        15: ("menu_mg_math_q1", 1, script_math(), "掌柜算账"),
        16: ("menu_mg_guess_q1", 3, script_guess(), "寨门暗号"),
        17: ("menu_mg_riddle_q1", 5, script_riddle(), "古井灯谜"),
        18: ("menu_mg_tictactoe_row", 5, script_tictactoe(), "老槐对弈"),
        19: ("menu_mg_whack_q1", 5, script_whack(), "菜地护粮"),
        20: ("menu_mg_rps_q1", 1, script_rps(), "客栈酒令"),
    }
    for n in root["children"]:
        nid = n["id"]
        if nid in mg_map:
            first_menu, back_id, sc, label = mg_map[nid]
            n["menu"] = first_menu
            n["script"] = sc
            n["timeoutSeconds"] = 60
            n["timeoutJump"] = f"0:{back_id}"
            n["timeoutText"] = f"【限时结束】「{label}」已到 60 秒总时限，自动返回出发场景。"
            orig = [l for l in (n.get("originText") or [])
                    if ("进入后会弹出" not in l and "关闭菜单" not in l and "限时" not in l)]
            orig.append("每题都有明确题干、固定答案按钮与默认值；15 秒（打地鼠 10 秒）未选会自动采用默认并提示。本模板 60 秒总时限，到点自动返回出发场景。")
            n["originText"] = orig
        if nid in (8, 9, 10, 11, 12, 13):
            back = {8: 1, 9: 2, 10: 2, 11: 3, 12: 4, 13: 6}[nid]
            n["timeoutSeconds"] = 60
            n["timeoutJump"] = f"0:{back}"
            n["timeoutText"] = "【限时结束】战斗模板已到 60 秒总时限，自动返回出发场景。"
            orig = [l for l in (n.get("originText") or []) if "实时规则" not in l]
            orig.append("实时规则：每回合 8 秒倒计时，超时自动采用默认动作并提示；整场 42 秒强制收场，章节 60 秒总时限自动返回。")
            n["originText"] = orig

    # Battles: realtime defaults + 8s turn + 42s total
    for b in p.get("battles", []):
        mode = (b.get("mode") or "duel").lower()
        b["defaultAction"] = {"duel": "attack", "tactical": "block", "quick": "steady"}.get(mode, "attack")
        b["turnSeconds"] = 8
        b["totalSeconds"] = 42

    # Add click/sfx to interactive items where missing (dynamic button feedback)
    for m in p["menus"]:
        if m["id"].startswith("menu_mg_"):
            continue
        for it in m.get("items", []):
            if not it.get("sound") and it.get("action") != "close":
                it["sound"] = "click"

    with open(PROJECT, "w", encoding="utf-8") as f:
        json.dump(p, f, ensure_ascii=False, indent=2)
    print("upgraded", PROJECT, "menus", len(p["menus"]),
          "mg nodes", len(mg_map), "battles", len(p.get("battles", [])))


if __name__ == "__main__":
    main()