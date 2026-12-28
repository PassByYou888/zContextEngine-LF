unit zcontext_editor.gametemplates;

{ 内置战斗 / 即时响应模板库（v1.0.6 起移除数字小游戏模板入口）。

  设计目标：
  - 战斗模板：全屏实时模板，固定战斗规则（模式、数值、回合、冷却、默认动作、超时收场），
    插入时在工程中注册战斗定义，并在根节点下生成可“再战一场”的战斗章节；战斗期间禁止主屏滚动消息。
  - 即时响应模板：半屏底部模板（displayMode=half），保留上方卷动正文；子菜单最多 6 项，建议 ≤5 项。
  - 显示模式只有两种：half（半屏底部）与 full（全屏占满、点击任意按钮立即关闭、禁止主屏滚动消息）。

  所有模板均为纯 v2 文本数据（菜单 / 战斗 / 脚本 / 节点），不依赖额外图片或音频资源。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Variants, StrUtils,
  Z.ContextEngine.V2, Z.ContextEditor.Core;

const
  TemplateKindBattle = 0;
  TemplateKindMiniGame = 1;
  TemplateKindInteraction = 2;

type
  TBattleTemplateSpec = record
    Key: string;
    Title: string;
    Mode: string;
    Summary: string;
    Description: string;
    Intro: string;
    WinText: string;
    LoseText: string;
    FleeText: string;
    Seed: Integer;
    MaxRounds: Integer;
    AllowFlee: Boolean;
    PlayerName: string;
    PlayerTitle: string;
    PlayerHp: Integer;
    PlayerAtk: Integer;
    PlayerDef: Integer;
    PlayerQi: Integer;
    PlayerSpeed: Integer;
    PlayerCrit: Integer;
    EnemyName: string;
    EnemyTitle: string;
    EnemyHp: Integer;
    EnemyAtk: Integer;
    EnemyDef: Integer;
    EnemyQi: Integer;
    EnemySpeed: Integer;
    EnemyCrit: Integer;
  end;

  TMiniGameTemplateSpec = record
    Key: string;
    Title: string;
    Summary: string;
  end;

  TInteractionTemplateSpec = record
    Key: string;
    Title: string;
    Summary: string;
    Intro: string;
  end;

function BattleTemplateCount: Integer;
function BattleTemplateSpecAt(AIndex: Integer): TBattleTemplateSpec;
function BattleTemplatePreview(AIndex: Integer): UTF8String;

function MiniGameTemplateCount: Integer;
function MiniGameTemplateSpecAt(AIndex: Integer): TMiniGameTemplateSpec;
function MiniGameTemplatePreview(AIndex: Integer): UTF8String;

function InteractionTemplateCount: Integer;
function InteractionTemplateSpecAt(AIndex: Integer): TInteractionTemplateSpec;
function InteractionTemplatePreview(AIndex: Integer): UTF8String;

function InsertBattleTemplate(AProject: TV2Project; AIndex: Integer;
  out ANewNode: TV2Node; out AInfo: string): Boolean;
function InsertMiniGameTemplate(AProject: TV2Project; AIndex: Integer;
  out ANewNode: TV2Node; out AInfo: string): Boolean;

{ 一键闭环插入：在入口场景自动添加“进入模板”的选项，在模板章节内自动添加
  “结束并返回”的选项，跳转指向返回场景。路径格式为 0:场景ID[ :子节点ID ]。 }
function InsertBattleTemplateEx(AProject: TV2Project; AIndex: Integer;
  const AEntryScenePath, AReturnPath, AEntryText: string; AAddEntry: Boolean;
  out ANewNode: TV2Node; out AInfo: string): Boolean;
function InsertMiniGameTemplateEx(AProject: TV2Project; AIndex: Integer;
  const AEntryScenePath, AReturnPath, AEntryText: string; AAddEntry: Boolean;
  out ANewNode: TV2Node; out AInfo: string): Boolean;
function InsertInteractionTemplateEx(AProject: TV2Project; AIndex: Integer;
  const AEntryScenePath, AReturnPath, AEntryText: string; AAddEntry: Boolean;
  out ANewNode: TV2Node; out AInfo: string): Boolean;

implementation

const
  SCRIPT_USES = 'uses Bytecode, DataFrameEngine, ContextEngine, CoreClasses, System, Game, Variants;';

  { 每个内嵌脚本都包含标准 uses / Loaded / OutHere / 生命周期过程，
    兼容 Z.PascalScript 的旧式片段编译（eskLegacyFragment）。 }

function BattleTemplateCount: Integer;
begin
  Result := 6;
end;

function BattleTemplateSpecAt(AIndex: Integer): TBattleTemplateSpec;
begin
  Result.Key := '';
  Result.Title := '';
  Result.Mode := 'duel';
  Result.Summary := '';
  Result.Description := '';
  Result.Intro := '';
  Result.WinText := '';
  Result.LoseText := '';
  Result.FleeText := '';
  Result.Seed := 20261228;
  Result.MaxRounds := 20;
  Result.AllowFlee := True;
  Result.PlayerName := '挑战者';
  Result.PlayerTitle := '模板固定阵容';
  Result.PlayerHp := 100;
  Result.PlayerAtk := 18;
  Result.PlayerDef := 8;
  Result.PlayerQi := 60;
  Result.PlayerSpeed := 12;
  Result.PlayerCrit := 12;
  Result.EnemyName := '对手';
  Result.EnemyTitle := '模板敌人';
  Result.EnemyHp := 60;
  Result.EnemyAtk := 12;
  Result.EnemyDef := 4;
  Result.EnemyQi := 20;
  Result.EnemySpeed := 8;
  Result.EnemyCrit := 6;

  case AIndex of
    0:
      begin
        Result.Key := 'duel_bandit';
        Result.Title := '初出茅庐 · 拦路小贼';
        Result.Mode := 'duel';
        Result.Summary := '回合对决 · 固定规则：20 回合上限，可撤退；敌方血量 58，攻 11 防 4。';
        Result.Description := '回合对决模板：出剑、绝招、守势、调息、撤退。适合开场教学或山道小贼遭遇战。';
        Result.Intro := '拦路小贼横刀当道：“此山是我开！留下买路财！”';
        Result.WinText := '小贼被击退，跪地求饶。';
        Result.LoseText := '你被小贼逼退，气血翻涌。';
        Result.FleeText := '你抽身退出了战斗。';
        Result.Seed := 20261228;
        Result.MaxRounds := 20;
        Result.AllowFlee := True;
        Result.PlayerHp := 100;
        Result.PlayerAtk := 18;
        Result.PlayerDef := 8;
        Result.PlayerQi := 60;
        Result.PlayerSpeed := 12;
        Result.PlayerCrit := 12;
        Result.EnemyName := '拦路小贼';
        Result.EnemyTitle := '山道毛贼';
        Result.EnemyHp := 58;
        Result.EnemyAtk := 11;
        Result.EnemyDef := 4;
        Result.EnemyQi := 20;
        Result.EnemySpeed := 8;
        Result.EnemyCrit := 6;
      end;
    1:
      begin
        Result.Key := 'duel_sparring';
        Result.Title := '擂台切磋 · 刀客对练';
        Result.Mode := 'duel';
        Result.Summary := '回合对决 · 固定规则：15 回合上限，可撤退；双方攻防接近，偏技术对练。';
        Result.Description := '回合对决模板：双方属性接近、回合更短，适合武馆切磋、擂台比试或训练关。';
        Result.Intro := '擂台四周鼓声雷动，对练刀客抱拳道：“请赐教！”';
        Result.WinText := '你一记漂亮的收招赢得满堂喝彩。';
        Result.LoseText := '你惜败一招，对练刀客收刀致意。';
        Result.FleeText := '你跳出擂台，拱手认输。';
        Result.Seed := 20261230;
        Result.MaxRounds := 15;
        Result.AllowFlee := True;
        Result.PlayerHp := 90;
        Result.PlayerAtk := 16;
        Result.PlayerDef := 9;
        Result.PlayerQi := 55;
        Result.PlayerSpeed := 11;
        Result.PlayerCrit := 10;
        Result.EnemyName := '对练刀客';
        Result.EnemyTitle := '擂台教习';
        Result.EnemyHp := 70;
        Result.EnemyAtk := 13;
        Result.EnemyDef := 6;
        Result.EnemyQi := 35;
        Result.EnemySpeed := 10;
        Result.EnemyCrit := 8;
      end;
    2:
      begin
        Result.Key := 'tactical_chief';
        Result.Title := '见招拆招 · 黑风高手';
        Result.Mode := 'tactical';
        Result.Summary := '见招拆招 · 固定规则：20 回合上限，可撤退；观察对手意图，破招 / 格挡 / 抢攻 / 养气。';
        Result.Description := '见招拆招模板：对手意图循环固定，蓄力用破招、重击用格挡、扰心或守势用抢攻、拿不准可养气。';
        Result.Intro := '黑衣高手缓缓拔刀：“看清楚了，再接我这一招。”';
        Result.WinText := '高手收刀颔首：“后生可畏。”';
        Result.LoseText := '你被招式压制，只得退出战圈。';
        Result.FleeText := '你借势后撤，脱离了高手的气机封锁。';
        Result.Seed := 20261229;
        Result.MaxRounds := 20;
        Result.AllowFlee := True;
        Result.PlayerHp := 100;
        Result.PlayerAtk := 18;
        Result.PlayerDef := 8;
        Result.PlayerQi := 60;
        Result.PlayerSpeed := 12;
        Result.PlayerCrit := 12;
        Result.EnemyName := '黑风高手';
        Result.EnemyTitle := '山寨二当家';
        Result.EnemyHp := 82;
        Result.EnemyAtk := 16;
        Result.EnemyDef := 8;
        Result.EnemyQi := 50;
        Result.EnemySpeed := 14;
        Result.EnemyCrit := 12;
      end;
    3:
      begin
        Result.Key := 'tactical_boss';
        Result.Title := '守关首领 · 高压见招拆招';
        Result.Mode := 'tactical';
        Result.Summary := '见招拆招 · 固定规则：25 回合上限，不可撤退；首领血厚攻高，适合章节 Boss 战。';
        Result.Description := '见招拆招模板（Boss 向）：不可撤退，敌方速度与暴击都更高，适合作为守关首领的固定规则战。';
        Result.Intro := '守关首领把鬼头刀往地上一顿：“想过此关，先问过我手里的刀！”';
        Result.WinText := '守关首领掷刀认输，让开了身后的关卡。';
        Result.LoseText := '首领攻势如潮，你被逼退关外。';
        Result.FleeText := '此战退无可退。';
        Result.Seed := 20261231;
        Result.MaxRounds := 25;
        Result.AllowFlee := False;
        Result.PlayerHp := 110;
        Result.PlayerAtk := 19;
        Result.PlayerDef := 9;
        Result.PlayerQi := 70;
        Result.PlayerSpeed := 13;
        Result.PlayerCrit := 14;
        Result.EnemyName := '守关首领';
        Result.EnemyTitle := '关隘之主';
        Result.EnemyHp := 110;
        Result.EnemyAtk := 20;
        Result.EnemyDef := 9;
        Result.EnemyQi := 65;
        Result.EnemySpeed := 15;
        Result.EnemyCrit := 15;
      end;
    4:
      begin
        Result.Key := 'quick_ambush';
        Result.Title := '山贼伏击 · 快速推演';
        Result.Mode := 'quick';
        Result.Summary := '快速推演 · 固定规则：20 回合上限，可撤退；自动推演整场战斗，适合过场与杂兵战。';
        Result.Description := '快速推演模板：自动推演战斗结果并生成战报，适合需要快速交代胜负的伏击、遭遇战。';
        Result.Intro := '两侧草丛忽然一阵晃动，数名山贼从林中扑出！';
        Result.WinText := '伏击的山贼被打散，仓皇逃入林中。';
        Result.LoseText := '山贼人多势众，你只得边打边退。';
        Result.FleeText := '你抢入林间岔路，甩开了伏击的山贼。';
        Result.Seed := 20261232;
        Result.MaxRounds := 20;
        Result.AllowFlee := True;
        Result.PlayerHp := 100;
        Result.PlayerAtk := 18;
        Result.PlayerDef := 8;
        Result.PlayerQi := 60;
        Result.PlayerSpeed := 12;
        Result.PlayerCrit := 12;
        Result.EnemyName := '伏击山贼';
        Result.EnemyTitle := '林间伏兵';
        Result.EnemyHp := 75;
        Result.EnemyAtk := 12;
        Result.EnemyDef := 5;
        Result.EnemyQi := 30;
        Result.EnemySpeed := 9;
        Result.EnemyCrit := 7;
      end;
    5:
      begin
        Result.Key := 'quick_deathmatch';
        Result.Title := '生死决战 · 极难快速推演';
        Result.Mode := 'quick';
        Result.Summary := '快速推演 · 固定规则：30 回合上限，不可撤退；敌方血厚攻高、速度更快，极高难度。';
        Result.Description := '快速推演模板（极难）：不可撤退，敌方全面压制玩家，适合终章前的高风险生死战。';
        Result.Intro := '四野无风，杀气凝成白雾。对面之人缓缓道：“今日，只能走一个。”';
        Result.WinText := '你撑到了最后，对手轰然倒地。';
        Result.LoseText := '你力竭倒地，眼前渐渐发黑。';
        Result.FleeText := '生死之战，没有退路。';
        Result.Seed := 20261233;
        Result.MaxRounds := 30;
        Result.AllowFlee := False;
        Result.PlayerHp := 105;
        Result.PlayerAtk := 20;
        Result.PlayerDef := 10;
        Result.PlayerQi := 70;
        Result.PlayerSpeed := 14;
        Result.PlayerCrit := 15;
        Result.EnemyName := '生死大敌';
        Result.EnemyTitle := '极难对手';
        Result.EnemyHp := 120;
        Result.EnemyAtk := 21;
        Result.EnemyDef := 10;
        Result.EnemyQi := 70;
        Result.EnemySpeed := 16;
        Result.EnemyCrit := 16;
      end;
  end;
end;

function U8(const S: UnicodeString): UTF8String;
{ 把任意代码页的 string / 拼接表达式转换成干净的 UTF-8 字节串。
  FPC 的字符串拼接结果可能落在系统代码页（CP936），不能直接当作 UTF-8 写入模型或界面。 }
begin
  Result := UTF8Encode(S);
end;

function LinesToU8(L: TStringList): UTF8String;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to L.Count - 1 do
  begin
    if i > 0 then
      Result := Result + UTF8String(#13#10);
    Result := Result + U8(L[i]);
  end;
end;

function BattleTemplatePreview(AIndex: Integer): UTF8String;
var
  s: TBattleTemplateSpec;
  sl: TStringList;
begin
  s := BattleTemplateSpecAt(AIndex);
  sl := TStringList.Create;
  try
    sl.Add('【' + s.Title + '】');
    sl.Add('模式：' + s.Mode);
    sl.Add(s.Summary);
    sl.Add(s.Description);
    sl.Add('开场白：' + s.Intro);
    sl.Add('玩家：' + s.PlayerName + '（HP ' + IntToStr(s.PlayerHp) + ' / 攻 ' + IntToStr(s.PlayerAtk) +
      ' / 防 ' + IntToStr(s.PlayerDef) + ' / 气 ' + IntToStr(s.PlayerQi) + ' / 速 ' +
      IntToStr(s.PlayerSpeed) + ' / 暴 ' + IntToStr(s.PlayerCrit) + '）');
    sl.Add('敌方：' + s.EnemyName + '（HP ' + IntToStr(s.EnemyHp) + ' / 攻 ' + IntToStr(s.EnemyAtk) +
      ' / 防 ' + IntToStr(s.EnemyDef) + ' / 气 ' + IntToStr(s.EnemyQi) + ' / 速 ' +
      IntToStr(s.EnemySpeed) + ' / 暴 ' + IntToStr(s.EnemyCrit) + '）');
    sl.Add('回合上限：' + IntToStr(s.MaxRounds) + '；可撤退：' + BoolToStr(s.AllowFlee, '是', '否'));
    sl.Add('');
    sl.Add('插入后会：① 注册战斗定义；② 在根节点下新增可运行的战斗章节（自动进入战斗，并带“再战一场”选项）；'
      + '③ 在入口场景自动添加一个选项按钮，章节内附“收手离开 · 返回”选项，点击即可回到出发场景，形成可进可出的闭环。');
    sl.Add('');
    sl.Add('实时战斗规则（固定生产约定）：');
    sl.Add('· 单回合 8 秒倒计时，超时自动采用默认动作（对决=attack 攻击 / 见招拆招=block 格挡 / 快速推演=steady 稳健），并在战斗日志提示玩家。');
    sl.Add('· 整场战斗 42 秒强制收场并自动返回场景；章节总时限 60 秒，到点自动退出。');
    Result := LinesToU8(sl);
  finally
    sl.Free;
  end;
end;

function MiniGameTemplateCount: Integer;
begin
  Result := 7;
end;

function MiniGameTemplateSpecAt(AIndex: Integer): TMiniGameTemplateSpec;
begin
  Result.Key := '';
  Result.Title := '';
  Result.Summary := '';
  case AIndex of
    0:
      begin
        Result.Key := 'clicknum';
        Result.Title := '点数字';
        Result.Summary := '按提示点击对应数字按钮，共 5 轮，答对计分。最轻量的“点数字”互动。';
      end;
    1:
      begin
        Result.Key := 'guess';
        Result.Title := '猜数字';
        Result.Summary := '1~10 的数字猜谜，3 次机会，每次提示大了或小了。';
      end;
    2:
      begin
        Result.Key := 'math';
        Result.Title := '数字心算';
        Result.Summary := '4 道加减乘法题，从数字按钮里选出正确答案，答对计分。';
      end;
    3:
      begin
        Result.Key := 'riddle';
        Result.Title := '猜谜';
        Result.Summary := '3 则四选一灯谜，答完给得分与解析。';
      end;
    4:
      begin
        Result.Key := 'tictactoe';
        Result.Title := '井字棋';
        Result.Summary := '3x3 对棋：你执 X 先手，AI 执 O，点格子编号落子，自动判胜负与平局。';
      end;
    5:
      begin
        Result.Key := 'whack';
        Result.Title := '打地鼠';
        Result.Summary := '地鼠在 A/B/C 三个洞口轮流冒头，6 次机会，点中计分。';
      end;
    6:
      begin
        Result.Key := 'rps';
        Result.Title := '石头剪刀布';
        Result.Summary := '三局两胜，对手按固定顺序出拳，点按钮选择石头 / 剪刀 / 布。';
      end;
  end;
end;

function MiniGameTemplatePreview(AIndex: Integer): UTF8String;
var
  s: TMiniGameTemplateSpec;
  sl: TStringList;
begin
  s := MiniGameTemplateSpecAt(AIndex);
  sl := TStringList.Create;
  try
    sl.Add('【' + s.Title + '】');
    sl.Add(s.Summary);
    sl.Add('');
    sl.Add('固定生产规则（所有小游戏模板必须遵守）：');
    sl.Add('· 任何选择界面最多 5 个选项（硬上限 6 个），小游戏答案按钮使用紧凑样式。');
    sl.Add('· 每道题都要有明确题干（菜单标题 + 副标题/对话流）和固定答案按钮；题目媒体可选图片、视频、声音（menu.questionImage / questionVideo / questionSound）。');
    sl.Add('· 每题必须有默认答案（defaultId）与单题超时（timeoutSeconds，本模板 10~15 秒）；超时自动采用默认答案并提示玩家。');
    sl.Add('· 整个小游戏章节有强制总时限（timeoutSeconds=60）与自动返回目标（timeoutJump），到点自动退出，保护游戏流畅。');
    sl.Add('');
    sl.Add('插入后会：① 注册子菜单 ' + s.Key + ' 的题目菜单（每题独立菜单，自带题干、答案、默认值与超时）；② 在根节点下新增小游戏章节“小游戏 · ' +
      s.Title + '”（进入后自动弹出第一题）；' +
      '③ 在入口场景自动添加一个选项按钮，章节内附“重新打开小游戏”和“结束小游戏 · 返回”选项；' +
      '④ 关闭菜单或超时后可用返回选项离开，全程闭环。');
    Result := LinesToU8(sl);
  finally
    sl.Free;
  end;
end;

function InteractionTemplateCount: Integer;
begin
  Result := 2;
end;

function InteractionTemplateSpecAt(AIndex: Integer): TInteractionTemplateSpec;
begin
  Result.Key := '';
  Result.Title := '';
  Result.Summary := '';
  Result.Intro := '';
  case AIndex of
    0:
      begin
        Result.Key := 'instant_inquire';
        Result.Title := '即时响应 · 打听消息';
        Result.Summary := '点场景里的入口按钮，立刻弹出子菜单；每问一句都即时给出回应并可继续问，点“告辞离开”收起菜单，点“结束互动 · 返回”回到出发场景。';
        Result.Intro := '你走到对方面前，抱拳询问：“这位朋友，可否借一步说话？”';
      end;
    1:
      begin
        Result.Key := 'instant_event';
        Result.Title := '即时响应 · 奇遇抉择';
        Result.Summary := '点场景里的入口按钮，立刻弹出事件子菜单；三个抉择各有即时结果并可继续选择，也可告辞收起，结束后返回出发场景。';
        Result.Intro := '前方人群围成一圈，似乎正有一桩奇遇等你拿主意。';
      end;
  end;
end;

function InteractionTemplatePreview(AIndex: Integer): UTF8String;
var
  s: TInteractionTemplateSpec;
  sl: TStringList;
begin
  s := InteractionTemplateSpecAt(AIndex);
  sl := TStringList.Create;
  try
    sl.Add('【' + s.Title + '】');
    sl.Add(s.Summary);
    sl.Add('');
    sl.Add('固定生产约定（即时响应）：');
    sl.Add('· 默认半屏（displayMode=half）：只占下方数值与按钮区，上方卷动正文保持可见可滚。');
    sl.Add('· 子菜单最多 6 项（建议 ≤5 项），每项都有明确题干；点选后回应写入对话流；点“告辞离开”收起子菜单。');
    sl.Add('· 若改为全屏（displayMode=full）：占满整屏、禁止主屏滚动消息，点任意按钮模板立即关闭，由脚本处理后续。');
    sl.Add('');
    sl.Add('插入后会：① 注册子菜单 tpl_interact_' + s.Key + '；② 在根节点下新增互动章节（进入后自动弹出子菜单）；'
      + '③ 入口场景自动添加“' + s.Title + '”选项按钮，章节内附“结束互动 · 返回”回到出发场景。');
    Result := LinesToU8(sl);
  finally
    sl.Free;
  end;
end;

procedure SetScriptCode(AScript: TV2Script; const AText: UTF8String);
var
  i, start: Integer;
  line: UTF8String;

  procedure FlushLine(const L: UTF8String);
  var
    s: UTF8String;
  begin
    s := L;
    if (Length(s) > 0) and (s[Length(s)] = #13) then
      SetLength(s, Length(s) - 1);
    AScript.Code.Add(s);
  end;

begin
  AScript.Code.Clear;
  start := 1;
  for i := 1 to Length(AText) do
    if AText[i] = #10 then
    begin
      line := Copy(AText, start, i - start);
      FlushLine(line);
      start := i + 1;
    end;
  if start <= Length(AText) then
  begin
    line := Copy(AText, start, Length(AText) - start + 1);
    FlushLine(line);
  end;
end;

function UniqueId(P: TV2Project; const APrefix, AKey: string; AIsBattle: Boolean): string;
var
  n: Integer;
  id: UTF8String;
begin
  n := 1;
  repeat
    if n = 1 then
      id := U8(APrefix + AKey)
    else
      id := U8(APrefix + AKey + '_' + IntToStr(n));
    if AIsBattle then
    begin
      if P.FindBattle(id) = nil then Exit(string(id));
    end
    else
    begin
      if P.FindMenu(id) = nil then Exit(string(id));
    end;
    Inc(n);
  until n > 9999;
  Result := string(id);
end;

function CreateSceneNode(P: TV2Project; const ATitle: UTF8String): TV2Node;
var
  id: Integer;
begin
  id := NextChildNodeID(P.Root);
  Result := P.Root.AddChild('Interactive', id);
  Result.Text := ATitle;
  Result.Expanded := True;
  Result.VisibledTitle := True;
  Result.Visible := True;
  Result.ActiveOriginTextIndex := -1;
  Result.ActivePlanIndex := -1;
  Result.LinkTaskProgress := -1;
  if P.Root.Entry = '' then
    P.Root.Entry := U8('0:' + IntToStr(id));
end;

function SubReplayScript: UTF8String; forward;

function AddJumpSub(AProject: TV2Project; AParent: TV2Node; const AText, ADetail, AJump: string;
  const AScript: string): TV2Node;
begin
  Result := AParent.AddChild('InteractiveSub', NextChildNodeID(AParent));
  Result.Text := U8(AText);
  Result.Detail := U8(ADetail);
  Result.Visible := True;
  Result.UsesPopupJump := False;
  Result.ActiveOriginTextIndex := -1;
  Result.ActivePlanIndex := -1;
  Result.LinkTaskProgress := -1;
  Result.Jump := U8(AJump);
  Result.Script.Active := True;
  Result.Script.Style := 'pascal';
  SetScriptCode(Result.Script, AScript);
end;

function AddReplaySub(AProject: TV2Project; AParent: TV2Node; const AText, ADetail: string;
  const AScript: string): TV2Node;
begin
  Result := AddJumpSub(AProject, AParent, AText, ADetail, '0:' + IntToStr(AParent.ID), AScript);
end;

function ResolveExitPath(AProject: TV2Project; const AEntryScenePath, AReturnPath: string;
  ANewNode: TV2Node): string;
begin
  if (AReturnPath <> '') and (FindNodeByPath(AProject, U8Text(AReturnPath)) <> nil) then
    Result := AReturnPath
  else if (AEntryScenePath <> '') and (FindNodeByPath(AProject, U8Text(AEntryScenePath)) <> nil) then
    Result := AEntryScenePath
  else if AProject.Root.Entry <> '' then
    Result := string(AProject.Root.Entry)
  else
    Result := '0:' + IntToStr(ANewNode.ID);
end;

function AttachEntryChoice(AProject: TV2Project; const AEntryScenePath, AEntryText,
  ADetail, ATargetPath: string): Boolean;
var
  entryNode: TV2Node;
  sub: TV2Node;
begin
  Result := False;
  if (AEntryScenePath = '') or (ATargetPath = '') then Exit;
  entryNode := FindNodeByPath(AProject, U8Text(AEntryScenePath));
  if entryNode = nil then Exit;
  sub := AddJumpSub(AProject, entryNode, AEntryText, ADetail, ATargetPath, SubReplayScript);
  Result := sub <> nil;
end;

function SubReplayScript: UTF8String;
var
  sl: TStringList;
begin
  sl := TStringList.Create;
  try
    sl.Add(SCRIPT_USES);
    sl.Add('');
    sl.Add('var');
    sl.Add('  Node : TContextEngineInteractiveSubNode;');
    sl.Add('');
    sl.Add('procedure Loaded;');
    sl.Add('begin');
    sl.Add('  Node := TContextEngineInteractiveSubNode(Instance.Data);');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnVisible;');
    sl.Add('begin');
    sl.Add('  Node.Visible := True;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnJump;');
    sl.Add('begin');
    sl.Add('  // 跳转由节点 Jump 负责重新进入场景并重置本局');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnDestroy;');
    sl.Add('begin');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure Progress(deltaTime : Double);');
    sl.Add('begin');
    sl.Add('end;');
    Result := LinesToU8(sl);
  finally
    sl.Free;
  end;
end;

function BuildBattleSceneScript(const ASpec: TBattleTemplateSpec; const ABattleID: string): UTF8String;
var
  sl: TStringList;

  procedure Add(const S: string);
  begin
    sl.Add(S);
  end;

begin
  sl := TStringList.Create;
  try
    Add(SCRIPT_USES);
    Add('');
    Add('// 模板：' + ASpec.Title + '（固定规则战斗：' + ASpec.Mode + '）');
    Add('var');
    Add('  Node : TContextEngineInteractiveNode;');
    Add('');
    Add('procedure Loaded;');
    Add('begin');
    Add('  Node := TContextEngineInteractiveNode(Instance.Data);');
    Add('end;');
    Add('');
    Add('procedure OutHere;');
    Add('begin');
    Add('end;');
    Add('');
    Add('procedure OnBattleWin(UserData : Variant);');
    Add('begin');
    Add('  Game.InterfaceEngine.PostTextInfo(''【战斗胜利】' + ASpec.WinText + ''');');
    Add('  Game.InterfaceEngine.PostTextInfo(''可点下方“再战一场”按同一套固定规则重新开始。'');');
    Add('end;');
    Add('');
    Add('procedure OnBattleLose(UserData : Variant);');
    Add('begin');
    Add('  Game.InterfaceEngine.PostTextInfo(''【战斗落败】' + ASpec.LoseText + ''');');
    Add('  Game.InterfaceEngine.PostTextInfo(''可点下方“再战一场”重新挑战。'');');
    Add('end;');
    Add('');
    Add('procedure OnBattleFlee(UserData : Variant);');
    Add('begin');
    Add('  Game.InterfaceEngine.PostTextInfo(''【脱离战斗】' + ASpec.FleeText + ''');');
    Add('end;');
    Add('');
    Add('procedure InHere;');
    Add('begin');
    Add('  Game.InterfaceEngine.PostTextInfo(''【' + ASpec.Title + '】' + ASpec.Description + ''');');
    Add('  Game.InterfaceEngine.PostTextInfo(''固定规则：' + ASpec.Summary + ''');');
    Add('  Game.InterfaceEngine.StartBattle(''' + ABattleID + ''');');
    Add('end;');
    Add('');
    Add('procedure Progress(deltaTime : Double);');
    Add('begin');
    Add('end;');
    Result := LinesToU8(sl);
  finally
    sl.Free;
  end;
end;

function InsertBattleTemplateEx(AProject: TV2Project; AIndex: Integer;
  const AEntryScenePath, AReturnPath, AEntryText: string; AAddEntry: Boolean;
  out ANewNode: TV2Node; out AInfo: string): Boolean;
var
  s: TBattleTemplateSpec;
  b: TV2BattleDef;
  id, bid, path, exitPath, entryText: string;
begin
  Result := False;
  ANewNode := nil;
  AInfo := '';
  if (AProject = nil) or (AIndex < 0) or (AIndex >= BattleTemplateCount) then
  begin
    AInfo := '无效的战斗模板序号。';
    Exit;
  end;
  s := BattleTemplateSpecAt(AIndex);
  bid := UniqueId(AProject, 'tpl_battle_', s.Key, True);
  b := AProject.AddBattle(U8(bid));
  b.Title := U8(s.Title);
  b.Mode := U8(s.Mode);
  b.Description := U8(s.Description);
  b.Intro := U8(s.Intro);
  b.Seed := s.Seed;
  b.MaxRounds := s.MaxRounds;
  b.AllowFlee := s.AllowFlee;
  if s.Mode = 'tactical' then
    b.DefaultAction := 'block'
  else if s.Mode = 'quick' then
    b.DefaultAction := 'steady'
  else
    b.DefaultAction := 'attack';
  b.TurnSeconds := 8;
  b.TotalSeconds := 42;
  b.WinCallback := 'OnBattleWin';
  b.LoseCallback := 'OnBattleLose';
  b.FleeCallback := 'OnBattleFlee';
  b.WinText := U8(s.WinText);
  b.LoseText := U8(s.LoseText);
  b.FleeText := U8(s.FleeText);
  b.Player.Name := U8(s.PlayerName);
  b.Player.Title := U8(s.PlayerTitle);
  b.Player.Icon := '';
  b.Player.HP := s.PlayerHp;
  b.Player.Atk := s.PlayerAtk;
  b.Player.Def := s.PlayerDef;
  b.Player.Qi := s.PlayerQi;
  b.Player.Speed := s.PlayerSpeed;
  b.Player.Crit := s.PlayerCrit;
  b.Enemy.Name := U8(s.EnemyName);
  b.Enemy.Title := U8(s.EnemyTitle);
  b.Enemy.Icon := '';
  b.Enemy.HP := s.EnemyHp;
  b.Enemy.Atk := s.EnemyAtk;
  b.Enemy.Def := s.EnemyDef;
  b.Enemy.Qi := s.EnemyQi;
  b.Enemy.Speed := s.EnemySpeed;
  b.Enemy.Crit := s.EnemyCrit;

  ANewNode := CreateSceneNode(AProject, U8('战斗模板 · ' + s.Title));
  ANewNode.OriginText.Add(U8('【战斗模板】' + s.Title));
  ANewNode.OriginText.Add(U8(s.Summary));
  ANewNode.OriginText.Add(U8('进入本章后自动开始固定规则战斗，胜负后由脚本回调给出结果。'));
  ANewNode.Battle := U8(bid);
  ANewNode.Script.Active := True;
  ANewNode.Script.Style := 'pascal';
  SetScriptCode(ANewNode.Script, BuildBattleSceneScript(s, bid));

  id := IntToStr(ANewNode.ID);
  path := '0:' + id;
  AddReplaySub(AProject, ANewNode, '再战一场', '按同一套固定规则重新开始本场战斗。', SubReplayScript);

  exitPath := ResolveExitPath(AProject, AEntryScenePath, AReturnPath, ANewNode);
  ANewNode.TimeoutSeconds := 60;
  ANewNode.TimeoutJump := U8(exitPath);
  ANewNode.TimeoutText := U8('【限时结束】战斗模板已到 60 秒总时限，自动返回出发场景。');
  AddJumpSub(AProject, ANewNode, '收手离开 · 返回', '结束本战斗章节，返回出发场景。',
    exitPath, SubReplayScript);

  if AAddEntry then
  begin
    entryText := AEntryText;
    if entryText = '' then entryText := '挑战 · ' + s.Title;
    AttachEntryChoice(AProject, AEntryScenePath, entryText, s.Summary, path);
  end;

  AInfo := '已插入战斗模板“' + s.Title + '”：战斗定义 ' + bid + '，场景节点 ' + path +
    '；含“再战一场”“收手离开 · 返回”（→ ' + exitPath + '）' +
    IfThen(AAddEntry and (AEntryScenePath <> ''), '，并在入口 ' + AEntryScenePath + ' 添加了入口按钮。', '。');
  Result := True;
end;

function InsertBattleTemplate(AProject: TV2Project; AIndex: Integer;
  out ANewNode: TV2Node; out AInfo: string): Boolean;
begin
  Result := InsertBattleTemplateEx(AProject, AIndex, '', '', '', False, ANewNode, AInfo);
end;

procedure AddMenuCallbackItem(AMenu: TV2MenuDef; const AText, ACallback, AValue,
  ADetail: string);
var
  it: TV2MenuItem;
begin
  it := AMenu.AddItem;
  it.ID := U8(AValue);
  it.Text := U8(AText);
  it.Detail := U8(ADetail);
  it.Action := 'callback';
  it.Callback := U8(ACallback);
  it.Value := U8(AValue);
end;

procedure AddMenuRestartAndClose(AMenu: TV2MenuDef; const ARestartDetail: string);
var
  it: TV2MenuItem;
begin
  AddMenuCallbackItem(AMenu, '重新开始', 'OnMGRestart', 'restart', ARestartDetail);
  it := AMenu.AddItem;
  it.ID := U8('close');
  it.Text := U8('关闭菜单');
  it.Detail := U8('收起子菜单，返回当前场景。');
  it.Action := 'close';
end;

procedure InitQuestionMenu(M: TV2MenuDef; const ATitle, ASubtitle, ADefault: string;
  ATimeout: Integer);
begin
  M.Title := U8(ATitle);
  M.Subtitle := U8(ASubtitle);
  M.DefaultID := U8(ADefault);
  M.TimeoutSeconds := ATimeout;
  M.Compact := True;
end;

procedure AddQuestionOption(M: TV2MenuDef; const AID, AText, ACallback: string);
var
  it: TV2MenuItem;
begin
  it := M.AddItem;
  it.ID := U8(AID);
  it.Text := U8(AText);
  it.Action := 'callback';
  it.Callback := U8(ACallback);
  it.Value := U8(AID);
end;

procedure BuildMiniGameMenu(AProject: TV2Project; const AMenuID: UTF8String;
  AIndex: Integer; out ATitle, ASubtitle: string);
var
  m: TV2MenuDef;
  i: Integer;
  targets: array[1..5] of string;
  holes: array[1..6] of string;
begin
  ATitle := '';
  ASubtitle := '';
  case AIndex of
    0:
      begin
        ATitle := '小游戏 · 点数字';
        ASubtitle := '共 5 题，每题只有 5 个数字按钮；每题 15 秒未选自动默认选 5，60 秒总时限自动返回。';
        targets[1] := '7';
        targets[2] := '3';
        targets[3] := '9';
        targets[4] := '1';
        targets[5] := '5';
        for i := 1 to 5 do
        begin
          m := AProject.AddMenu(AMenuID + U8('_q' + IntToStr(i)));
          InitQuestionMenu(m,
            '第 ' + IntToStr(i) + ' 题：请点击数字 ' + targets[i],
            '题目：找出数字 ' + targets[i] + '。从下方 5 个数字按钮中选一个；超时自动默认选 5。',
            '5', 15);
          AddQuestionOption(m, '1', '1', 'OnMenuClick');
          AddQuestionOption(m, '3', '3', 'OnMenuClick');
          AddQuestionOption(m, '5', '5', 'OnMenuClick');
          AddQuestionOption(m, '7', '7', 'OnMenuClick');
          AddQuestionOption(m, '9', '9', 'OnMenuClick');
        end;
      end;
    1:
      begin
        ATitle := '小游戏 · 猜数字';
        ASubtitle := '3 次机会，从 4 个固定答案按钮中猜数；每次 15 秒默认选 5，60 秒总时限自动返回。';
        for i := 1 to 3 do
        begin
          m := AProject.AddMenu(AMenuID + U8('_q' + IntToStr(i)));
          InitQuestionMenu(m,
            '猜数字 · 第 ' + IntToStr(i) + ' 次机会',
            '题目：我心里想的是 3、5、7、9 中的哪一个？猜错会提示大了或小了；超时自动默认选 5。',
            '5', 15);
          AddQuestionOption(m, '3', '答案：3', 'OnMenuClick');
          AddQuestionOption(m, '5', '答案：5', 'OnMenuClick');
          AddQuestionOption(m, '7', '答案：7', 'OnMenuClick');
          AddQuestionOption(m, '9', '答案：9', 'OnMenuClick');
        end;
      end;
    2:
      begin
        ATitle := '小游戏 · 数字心算';
        ASubtitle := '4 道题，每题 4 个答案按钮；15 秒超时自动默认选默认项，60 秒总时限自动返回。';

        m := AProject.AddMenu(AMenuID + U8('_q1'));
        InitQuestionMenu(m, '第 1 题：3 + 4 = ?',
          '题目：3 + 4 等于多少？从下方 4 个答案按钮中选出正确结果；超时自动默认选 5。', '5', 15);
        AddQuestionOption(m, '5', '答案：5', 'OnMenuClick');
        AddQuestionOption(m, '6', '答案：6', 'OnMenuClick');
        AddQuestionOption(m, '7', '答案：7', 'OnMenuClick');
        AddQuestionOption(m, '8', '答案：8', 'OnMenuClick');

        m := AProject.AddMenu(AMenuID + U8('_q2'));
        InitQuestionMenu(m, '第 2 题：15 - 6 = ?',
          '题目：15 - 6 等于多少？从下方 4 个答案按钮中选出正确结果；超时自动默认选 7。', '7', 15);
        AddQuestionOption(m, '7', '答案：7', 'OnMenuClick');
        AddQuestionOption(m, '8', '答案：8', 'OnMenuClick');
        AddQuestionOption(m, '9', '答案：9', 'OnMenuClick');
        AddQuestionOption(m, '10', '答案：10', 'OnMenuClick');

        m := AProject.AddMenu(AMenuID + U8('_q3'));
        InitQuestionMenu(m, '第 3 题：3 × 4 = ?',
          '题目：3 乘以 4 等于多少？从下方 4 个答案按钮中选出正确结果；超时自动默认选 9。', '9', 15);
        AddQuestionOption(m, '9', '答案：9', 'OnMenuClick');
        AddQuestionOption(m, '12', '答案：12', 'OnMenuClick');
        AddQuestionOption(m, '15', '答案：15', 'OnMenuClick');
        AddQuestionOption(m, '18', '答案：18', 'OnMenuClick');

        m := AProject.AddMenu(AMenuID + U8('_q4'));
        InitQuestionMenu(m, '第 4 题：9 + 5 = ?',
          '题目：9 + 5 等于多少？从下方 4 个答案按钮中选出正确结果；超时自动默认选 11。', '11', 15);
        AddQuestionOption(m, '11', '答案：11', 'OnMenuClick');
        AddQuestionOption(m, '13', '答案：13', 'OnMenuClick');
        AddQuestionOption(m, '14', '答案：14', 'OnMenuClick');
        AddQuestionOption(m, '16', '答案：16', 'OnMenuClick');
      end;
    3:
      begin
        ATitle := '小游戏 · 猜谜';
        ASubtitle := '3 则灯谜，每则 4 个答案按钮；15 秒超时自动默认选 D，60 秒总时限自动返回。';

        m := AProject.AddMenu(AMenuID + U8('_q1'));
        InitQuestionMenu(m, '第 1 则灯谜',
          '题目：什么东西越洗越脏？从 A/B/C/D 中选出谜底；超时自动默认选 D。', 'D', 15);
        AddQuestionOption(m, 'A', 'A · 水', 'OnMenuClick');
        AddQuestionOption(m, 'B', 'B · 毛巾', 'OnMenuClick');
        AddQuestionOption(m, 'C', 'C · 锅', 'OnMenuClick');
        AddQuestionOption(m, 'D', 'D · 镜子', 'OnMenuClick');

        m := AProject.AddMenu(AMenuID + U8('_q2'));
        InitQuestionMenu(m, '第 2 则灯谜',
          '题目：一加一（打一字）？从 A/B/C/D 中选出谜底；超时自动默认选 D。', 'D', 15);
        AddQuestionOption(m, 'A', 'A · 二', 'OnMenuClick');
        AddQuestionOption(m, 'B', 'B · 王', 'OnMenuClick');
        AddQuestionOption(m, 'C', 'C · 十', 'OnMenuClick');
        AddQuestionOption(m, 'D', 'D · 三', 'OnMenuClick');

        m := AProject.AddMenu(AMenuID + U8('_q3'));
        InitQuestionMenu(m, '第 3 则灯谜',
          '题目：什么动物走路像人？从 A/B/C/D 中选出谜底；超时自动默认选 D。', 'D', 15);
        AddQuestionOption(m, 'A', 'A · 猴子', 'OnMenuClick');
        AddQuestionOption(m, 'B', 'B · 企鹅', 'OnMenuClick');
        AddQuestionOption(m, 'C', 'C · 熊', 'OnMenuClick');
        AddQuestionOption(m, 'D', 'D · 狗', 'OnMenuClick');
      end;
    4:
      begin
        ATitle := '小游戏 · 井字棋';
        ASubtitle := '3×3 对棋分两步点选（先选行再选列，每次 3 个按钮）；15 秒超时默认选 1，60 秒总时限自动返回。';
        m := AProject.AddMenu(AMenuID + U8('_row'));
        InitQuestionMenu(m, '井字棋 · 第 1 步：选行',
          '你执 X 先手。先选棋盘行（1 顶 / 2 中 / 3 底），下一步再选列；超时自动默认选 1。', '1', 15);
        AddQuestionOption(m, '1', '第 1 行（顶）', 'OnPickRow');
        AddQuestionOption(m, '2', '第 2 行（中）', 'OnPickRow');
        AddQuestionOption(m, '3', '第 3 行（底）', 'OnPickRow');

        m := AProject.AddMenu(AMenuID + U8('_col'));
        InitQuestionMenu(m, '井字棋 · 第 2 步：选列',
          '再选棋盘列（1 左 / 2 中 / 3 右），系统会在交叉格落子；超时自动默认选 1。', '1', 15);
        AddQuestionOption(m, '1', '第 1 列（左）', 'OnPickCol');
        AddQuestionOption(m, '2', '第 2 列（中）', 'OnPickCol');
        AddQuestionOption(m, '3', '第 3 列（右）', 'OnPickCol');
      end;
    5:
      begin
        ATitle := '小游戏 · 打地鼠';
        ASubtitle := '6 锤，每题 3 个洞口按钮；10 秒未选自动默认选 A，60 秒总时限自动返回。';
        holes[1] := 'B';
        holes[2] := 'A';
        holes[3] := 'C';
        holes[4] := 'C';
        holes[5] := 'A';
        holes[6] := 'B';
        for i := 1 to 6 do
        begin
          m := AProject.AddMenu(AMenuID + U8('_q' + IntToStr(i)));
          InitQuestionMenu(m,
            '打地鼠 · 第 ' + IntToStr(i) + ' 锤：地鼠在 ' + holes[i] + ' 洞',
            '题目：地鼠从 ' + holes[i] + ' 号洞口冒头，请点击对应洞口按钮；10 秒超时自动默认选 A。',
            'A', 10);
          AddQuestionOption(m, 'A', '洞口 A', 'OnMenuClick');
          AddQuestionOption(m, 'B', '洞口 B', 'OnMenuClick');
          AddQuestionOption(m, 'C', '洞口 C', 'OnMenuClick');
        end;
      end;
    6:
      begin
        ATitle := '小游戏 · 石头剪刀布';
        ASubtitle := '三局两胜，每局 3 个出拳按钮；15 秒未选自动默认出石头，60 秒总时限自动返回。';
        for i := 1 to 3 do
        begin
          m := AProject.AddMenu(AMenuID + U8('_q' + IntToStr(i)));
          InitQuestionMenu(m,
            '石头剪刀布 · 第 ' + IntToStr(i) + ' 局：请出拳',
            '题目：从石头 / 剪刀 / 布中选一个出拳（对手已暗定，开牌见分晓）；超时自动默认出石头。',
            'rock', 15);
          AddQuestionOption(m, 'rock', '✊ 石头', 'OnMenuClick');
          AddQuestionOption(m, 'scissors', '✌ 剪刀', 'OnMenuClick');
          AddQuestionOption(m, 'paper', '✋ 布', 'OnMenuClick');
        end;
      end;
  end;
end;

function ScriptHeader: TStringList;
begin
  Result := TStringList.Create;
  Result.Add(SCRIPT_USES);
  Result.Add('');
  Result.Add('// 内置小游戏模板脚本（Z.PascalScript）');
  Result.Add('var');
  Result.Add('  Node : TContextEngineInteractiveNode;');
  Result.Add('');
  Result.Add('procedure Loaded;');
  Result.Add('begin');
  Result.Add('  Node := TContextEngineInteractiveNode(Instance.Data);');
  Result.Add('end;');
  Result.Add('');
  Result.Add('procedure OutHere;');
  Result.Add('begin');
  Result.Add('end;');
  Result.Add('');
  Result.Add('procedure OnDestroy;');
  Result.Add('begin');
  Result.Add('end;');
  Result.Add('');
end;

function ScriptFooter: TStringList;
begin
  Result := TStringList.Create;
  Result.Add('procedure Progress(deltaTime : Double);');
  Result.Add('begin');
  Result.Add('end;');
end;

function BuildClickNumberScript(const AMenuID: string): UTF8String;
var
  sl, h, f: TStringList;
begin
  sl := TStringList.Create;
  h := ScriptHeader;
  f := ScriptFooter;
  try
    sl.Assign(h);
    sl.Add('function TargetOf(Rd : Integer) : string;');
    sl.Add('begin');
    sl.Add('  case Rd of');
    sl.Add('    1: Result := ''7'';');
    sl.Add('    2: Result := ''3'';');
    sl.Add('    3: Result := ''9'';');
    sl.Add('    4: Result := ''1'';');
    sl.Add('    5: Result := ''5'';');
    sl.Add('  else');
    sl.Add('    Result := ''2'';');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function MenuOf(N : Integer) : string;');
    sl.Add('begin');
    sl.Add('  Result := ''' + AMenuID + ''' + ''_q'' + IntToStr(N);');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure StartGame;');
    sl.Add('begin');
    sl.Add('  UVSet(Node.UserVariants, ''rd'', 1);');
    sl.Add('  UVSet(Node.UserVariants, ''sc'', 0);');
    sl.Add('  Game.InterfaceEngine.PostTextInfo(''【点数字】第 1 轮：请点击数字 '' + TargetOf(1) + ''。'');');
    sl.Add('  Game.InterfaceEngine.OpenMenu(MenuOf(1));');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure InHere;');
    sl.Add('begin');
    sl.Add('  StartGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnMGRestart(UserData : Variant);');
    sl.Add('begin');
    sl.Add('  StartGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnMenuClick(UserData : Variant);');
    sl.Add('var');
    sl.Add('  rd, sc : Integer;');
    sl.Add('  pick, target : string;');
    sl.Add('begin');
    sl.Add('  rd := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''rd'')));');
    sl.Add('  sc := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''sc'')));');
    sl.Add('  pick := NMVarToStr(UserData);');
    sl.Add('  target := TargetOf(rd);');
    sl.Add('  if pick = target then');
    sl.Add('  begin');
    sl.Add('    sc := sc + 1;');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''✔ 点对了！目标 '' + target + ''，当前得分 '' + IntToStr(sc) + ''。'');');
    sl.Add('  end');
    sl.Add('  else');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''✘ 你点了 '' + pick + ''，目标是 '' + target + ''，当前得分 '' + IntToStr(sc) + ''。'');');
    sl.Add('  UVSet(Node.UserVariants, ''sc'', sc);');
    sl.Add('  if rd >= 5 then');
    sl.Add('  begin');
    sl.Add('    UVSet(Node.UserVariants, ''rd'', 0);');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''【点数字】5 轮结束，最终得分 '' + IntToStr(sc) + '' / 5。'');');
    sl.Add('  end');
    sl.Add('  else');
    sl.Add('  begin');
    sl.Add('    rd := rd + 1;');
    sl.Add('    UVSet(Node.UserVariants, ''rd'', rd);');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''第 '' + IntToStr(rd) + '' 轮：请点击数字 '' + TargetOf(rd) + ''。'');');
    sl.Add('    Game.InterfaceEngine.OpenMenu(MenuOf(rd));');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.AddStrings(f);
    Result := LinesToU8(sl);
  finally
    f.Free;
    h.Free;
    sl.Free;
  end;
end;

function BuildGuessNumberScript(const AMenuID: string): UTF8String;
var
  sl, h, f: TStringList;
begin
  sl := TStringList.Create;
  h := ScriptHeader;
  f := ScriptFooter;
  try
    sl.Assign(h);
    sl.Add('function MenuOf(N : Integer) : string;');
    sl.Add('begin');
    sl.Add('  Result := ''' + AMenuID + ''' + ''_q'' + IntToStr(N);');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure StartGame;');
    sl.Add('begin');
    sl.Add('  UVSet(Node.UserVariants, ''used'', 0);');
    sl.Add('  Game.InterfaceEngine.PostTextInfo(''【猜数字】我想好了一个 1~10 的数字，你有 3 次机会，请点数字开始猜。'');');
    sl.Add('  Game.InterfaceEngine.OpenMenu(MenuOf(1));');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure InHere;');
    sl.Add('begin');
    sl.Add('  StartGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnMGRestart(UserData : Variant);');
    sl.Add('begin');
    sl.Add('  StartGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnMenuClick(UserData : Variant);');
    sl.Add('var');
    sl.Add('  used, guess : Integer;');
    sl.Add('begin');
    sl.Add('  used := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''used'')));');
    sl.Add('  guess := StrToInt(NMVarToStr(UserData));');
    sl.Add('  if guess = 7 then');
    sl.Add('  begin');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''✔ 猜中了！答案就是 7，你用了 '' + IntToStr(used + 1) + '' 次机会。'');');
    sl.Add('    Exit;');
    sl.Add('  end;');
    sl.Add('  used := used + 1;');
    sl.Add('  UVSet(Node.UserVariants, ''used'', used);');
    sl.Add('  if used >= 3 then');
    sl.Add('  begin');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''✘ 3 次机会用完了，答案是 7。'');');
    sl.Add('    Exit;');
    sl.Add('  end;');
    sl.Add('  if guess < 7 then');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''第 '' + IntToStr(used) + '' 次猜 '' + IntToStr(guess) + ''：小了。还有 '' + IntToStr(3 - used) + '' 次机会。'')');
    sl.Add('  else');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''第 '' + IntToStr(used) + '' 次猜 '' + IntToStr(guess) + ''：大了。还有 '' + IntToStr(3 - used) + '' 次机会。'');');
    sl.Add('  Game.InterfaceEngine.OpenMenu(MenuOf(used + 1));');
    sl.Add('end;');
    sl.Add('');
    sl.AddStrings(f);
    Result := LinesToU8(sl);
  finally
    f.Free;
    h.Free;
    sl.Free;
  end;
end;

function BuildMathScript(const AMenuID: string): UTF8String;
var
  sl, h, f: TStringList;
begin
  sl := TStringList.Create;
  h := ScriptHeader;
  f := ScriptFooter;
  try
    sl.Assign(h);
    sl.Add('function AnswerOf(Rd : Integer) : Integer;');
    sl.Add('begin');
    sl.Add('  case Rd of');
    sl.Add('    1: Result := 7;');
    sl.Add('    2: Result := 9;');
    sl.Add('    3: Result := 12;');
    sl.Add('    4: Result := 14;');
    sl.Add('  else');
    sl.Add('    Result := 0;');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function QuestionOf(Rd : Integer) : string;');
    sl.Add('begin');
    sl.Add('  case Rd of');
    sl.Add('    1: Result := ''3 + 4 = ?'';');
    sl.Add('    2: Result := ''15 - 6 = ?'';');
    sl.Add('    3: Result := ''3 × 4 = ?'';');
    sl.Add('    4: Result := ''9 + 5 = ?'';');
    sl.Add('  else');
    sl.Add('    Result := '''';');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function MenuOf(N : Integer) : string;');
    sl.Add('begin');
    sl.Add('  Result := ''' + AMenuID + ''' + ''_q'' + IntToStr(N);');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure StartGame;');
    sl.Add('begin');
    sl.Add('  UVSet(Node.UserVariants, ''rd'', 1);');
    sl.Add('  UVSet(Node.UserVariants, ''sc'', 0);');
    sl.Add('  Game.InterfaceEngine.PostTextInfo(''【数字心算】第 1 题：'' + QuestionOf(1) + '' 请在弹出菜单里选择答案。'');');
    sl.Add('  Game.InterfaceEngine.OpenMenu(MenuOf(1));');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure InHere;');
    sl.Add('begin');
    sl.Add('  StartGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnMGRestart(UserData : Variant);');
    sl.Add('begin');
    sl.Add('  StartGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnMenuClick(UserData : Variant);');
    sl.Add('var');
    sl.Add('  rd, sc, pick, ans : Integer;');
    sl.Add('begin');
    sl.Add('  rd := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''rd'')));');
    sl.Add('  sc := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''sc'')));');
    sl.Add('  pick := StrToInt(NMVarToStr(UserData));');
    sl.Add('  ans := AnswerOf(rd);');
    sl.Add('  if pick = ans then');
    sl.Add('  begin');
    sl.Add('    sc := sc + 1;');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''✔ 第 '' + IntToStr(rd) + '' 题答对了！当前得分 '' + IntToStr(sc) + ''。'');');
    sl.Add('  end');
    sl.Add('  else');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''✘ 第 '' + IntToStr(rd) + '' 题答错了，正确答案是 '' + IntToStr(ans) + ''。'');');
    sl.Add('  UVSet(Node.UserVariants, ''sc'', sc);');
    sl.Add('  if rd >= 4 then');
    sl.Add('  begin');
    sl.Add('    UVSet(Node.UserVariants, ''rd'', 0);');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''【数字心算】4 题结束，最终得分 '' + IntToStr(sc) + '' / 4。'');');
    sl.Add('  end');
    sl.Add('  else');
    sl.Add('  begin');
    sl.Add('    rd := rd + 1;');
    sl.Add('    UVSet(Node.UserVariants, ''rd'', rd);');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''第 '' + IntToStr(rd) + '' 题：'' + QuestionOf(rd) + '' 请在弹出菜单里选择答案。'');');
    sl.Add('    Game.InterfaceEngine.OpenMenu(MenuOf(rd));');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.AddStrings(f);
    Result := LinesToU8(sl);
  finally
    f.Free;
    h.Free;
    sl.Free;
  end;
end;

function BuildRiddleScript(const AMenuID: string): UTF8String;
var
  sl, h, f: TStringList;
begin
  sl := TStringList.Create;
  h := ScriptHeader;
  f := ScriptFooter;
  try
    sl.Assign(h);
    sl.Add('function AnswerOf(Rd : Integer) : string;');
    sl.Add('begin');
    sl.Add('  case Rd of');
    sl.Add('    1: Result := ''A'';');
    sl.Add('    2: Result := ''B'';');
    sl.Add('    3: Result := ''B'';');
    sl.Add('  else');
    sl.Add('    Result := ''A'';');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function RiddleOf(Rd : Integer) : string;');
    sl.Add('begin');
    sl.Add('  case Rd of');
    sl.Add('    1: Result := ''什么东西越洗越脏？ A. 水  B. 毛巾  C. 锅  D. 镜子'';');
    sl.Add('    2: Result := ''一加一（打一字）？ A. 二  B. 王  C. 十  D. 三'';');
    sl.Add('    3: Result := ''什么动物走路像人？ A. 猴子  B. 企鹅  C. 熊  D. 狗'';');
    sl.Add('  else');
    sl.Add('    Result := '''';');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function ExplainOf(Rd : Integer) : string;');
    sl.Add('begin');
    sl.Add('  case Rd of');
    sl.Add('    1: Result := ''答案是 A：水越洗越脏。'';');
    sl.Add('    2: Result := ''答案是 B：王（一加一）。'';');
    sl.Add('    3: Result := ''答案是 B：企鹅。'';');
    sl.Add('  else');
    sl.Add('    Result := '''';');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function MenuOf(N : Integer) : string;');
    sl.Add('begin');
    sl.Add('  Result := ''' + AMenuID + ''' + ''_q'' + IntToStr(N);');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure StartGame;');
    sl.Add('begin');
    sl.Add('  UVSet(Node.UserVariants, ''rd'', 1);');
    sl.Add('  UVSet(Node.UserVariants, ''sc'', 0);');
    sl.Add('  Game.InterfaceEngine.PostTextInfo(''【猜谜】第 1 则：'' + RiddleOf(1));');
    sl.Add('  Game.InterfaceEngine.OpenMenu(MenuOf(1));');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure InHere;');
    sl.Add('begin');
    sl.Add('  StartGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnMGRestart(UserData : Variant);');
    sl.Add('begin');
    sl.Add('  StartGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnMenuClick(UserData : Variant);');
    sl.Add('var');
    sl.Add('  rd, sc : Integer;');
    sl.Add('  pick : string;');
    sl.Add('begin');
    sl.Add('  rd := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''rd'')));');
    sl.Add('  sc := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''sc'')));');
    sl.Add('  pick := NMVarToStr(UserData);');
    sl.Add('  if pick = AnswerOf(rd) then');
    sl.Add('  begin');
    sl.Add('    sc := sc + 1;');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''✔ 答对了！'' + ExplainOf(rd));');
    sl.Add('  end');
    sl.Add('  else');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''✘ 答错了。'' + ExplainOf(rd));');
    sl.Add('  UVSet(Node.UserVariants, ''sc'', sc);');
    sl.Add('  if rd >= 3 then');
    sl.Add('  begin');
    sl.Add('    UVSet(Node.UserVariants, ''rd'', 0);');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''【猜谜】3 则灯谜结束，最终得分 '' + IntToStr(sc) + '' / 3。'');');
    sl.Add('  end');
    sl.Add('  else');
    sl.Add('  begin');
    sl.Add('    rd := rd + 1;');
    sl.Add('    UVSet(Node.UserVariants, ''rd'', rd);');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''第 '' + IntToStr(rd) + '' 则：'' + RiddleOf(rd));');
    sl.Add('    Game.InterfaceEngine.OpenMenu(MenuOf(rd));');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.AddStrings(f);
    Result := LinesToU8(sl);
  finally
    f.Free;
    h.Free;
    sl.Free;
  end;
end;

function BuildTicTacToeScript(const AMenuID: string): UTF8String;
var
  sl, h, f: TStringList;
begin
  sl := TStringList.Create;
  h := ScriptHeader;
  f := ScriptFooter;
  try
    sl.Assign(h);
    sl.Add('function Cell(Pos : Integer) : string;');
    sl.Add('begin');
    sl.Add('  Result := NMVarToStr(UVGet(Node.UserVariants, ''c'' + IntToStr(Pos)));');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure PutCell(Pos : Integer; Mark : string);');
    sl.Add('begin');
    sl.Add('  UVSet(Node.UserVariants, ''c'' + IntToStr(Pos), Mark);');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function BoardText : string;');
    sl.Add('begin');
    sl.Add('  Result := ''['' + Cell(1) + ''|'' + Cell(2) + ''|'' + Cell(3) + ''] ['' + Cell(4) + ''|'' + Cell(5) + ''|'' + Cell(6) + ''] ['' + Cell(7) + ''|'' + Cell(8) + ''|'' + Cell(9) + '']'';');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function Winner(Mark : string) : Boolean;');
    sl.Add('begin');
    sl.Add('  Result := False;');
    sl.Add('  if (Cell(1) = Mark) and (Cell(2) = Mark) and (Cell(3) = Mark) then begin Result := True; Exit; end;');
    sl.Add('  if (Cell(4) = Mark) and (Cell(5) = Mark) and (Cell(6) = Mark) then begin Result := True; Exit; end;');
    sl.Add('  if (Cell(7) = Mark) and (Cell(8) = Mark) and (Cell(9) = Mark) then begin Result := True; Exit; end;');
    sl.Add('  if (Cell(1) = Mark) and (Cell(4) = Mark) and (Cell(7) = Mark) then begin Result := True; Exit; end;');
    sl.Add('  if (Cell(2) = Mark) and (Cell(5) = Mark) and (Cell(8) = Mark) then begin Result := True; Exit; end;');
    sl.Add('  if (Cell(3) = Mark) and (Cell(6) = Mark) and (Cell(9) = Mark) then begin Result := True; Exit; end;');
    sl.Add('  if (Cell(1) = Mark) and (Cell(5) = Mark) and (Cell(9) = Mark) then begin Result := True; Exit; end;');
    sl.Add('  if (Cell(3) = Mark) and (Cell(5) = Mark) and (Cell(7) = Mark) then begin Result := True; Exit; end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function BoardFull : Boolean;');
    sl.Add('var');
    sl.Add('  i : Integer;');
    sl.Add('begin');
    sl.Add('  Result := True;');
    sl.Add('  for i := 1 to 9 do');
    sl.Add('    if Cell(i) = ''.'' then');
    sl.Add('    begin');
    sl.Add('      Result := False;');
    sl.Add('      Exit;');
    sl.Add('    end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function AIPick : Integer;');
    sl.Add('begin');
    sl.Add('  Result := 0;');
    sl.Add('  if Cell(5) = ''.'' then begin Result := 5; Exit; end;');
    sl.Add('  if Cell(1) = ''.'' then begin Result := 1; Exit; end;');
    sl.Add('  if Cell(3) = ''.'' then begin Result := 3; Exit; end;');
    sl.Add('  if Cell(7) = ''.'' then begin Result := 7; Exit; end;');
    sl.Add('  if Cell(9) = ''.'' then begin Result := 9; Exit; end;');
    sl.Add('  if Cell(2) = ''.'' then begin Result := 2; Exit; end;');
    sl.Add('  if Cell(4) = ''.'' then begin Result := 4; Exit; end;');
    sl.Add('  if Cell(6) = ''.'' then begin Result := 6; Exit; end;');
    sl.Add('  if Cell(8) = ''.'' then begin Result := 8; Exit; end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function RowMenu : string;');
    sl.Add('begin');
    sl.Add('  Result := ''' + AMenuID + ''' + ''_row'';');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function ColMenu : string;');
    sl.Add('begin');
    sl.Add('  Result := ''' + AMenuID + ''' + ''_col'';');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure NewGame;');
    sl.Add('var');
    sl.Add('  i : Integer;');
    sl.Add('begin');
    sl.Add('  for i := 1 to 9 do PutCell(i, ''.'');');
    sl.Add('  UVSet(Node.UserVariants, ''rowsel'', 0);');
    sl.Add('  Game.InterfaceEngine.PostTextInfo(''【井字棋】你执 X 先手，AI 执 O。棋盘：'' + BoardText + ''。请先在弹出菜单里选行，再选列。'');');
    sl.Add('  Game.InterfaceEngine.OpenMenu(RowMenu);');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure InHere;');
    sl.Add('begin');
    sl.Add('  NewGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnPickRow(UserData : Variant);');
    sl.Add('var');
    sl.Add('  row : Integer;');
    sl.Add('begin');
    sl.Add('  row := StrToInt(NMVarToStr(UserData));');
    sl.Add('  UVSet(Node.UserVariants, ''rowsel'', row);');
    sl.Add('  Game.InterfaceEngine.PostTextInfo(''已选第 '' + IntToStr(row) + '' 行，请在弹出菜单里选列（1 左 / 2 中 / 3 右）。'');');
    sl.Add('  Game.InterfaceEngine.OpenMenu(ColMenu);');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnPickCol(UserData : Variant);');
    sl.Add('var');
    sl.Add('  row, col, pos, ai : Integer;');
    sl.Add('begin');
    sl.Add('  row := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''rowsel'')));');
    sl.Add('  if row < 1 then row := 1;');
    sl.Add('  col := StrToInt(NMVarToStr(UserData));');
    sl.Add('  if col < 1 then col := 1;');
    sl.Add('  pos := (row - 1) * 3 + col;');
    sl.Add('  if Cell(pos) <> ''.'' then');
    sl.Add('  begin');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''第 '' + IntToStr(pos) + '' 格已有棋子，请重新选行再选列。'');');
    sl.Add('    Game.InterfaceEngine.OpenMenu(RowMenu);');
    sl.Add('    Exit;');
    sl.Add('  end;');
    sl.Add('  PutCell(pos, ''X'');');
    sl.Add('  if Winner(''X'') then');
    sl.Add('  begin');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''【井字棋】你赢了！棋盘：'' + BoardText + ''。'');');
    sl.Add('    Exit;');
    sl.Add('  end;');
    sl.Add('  if BoardFull then');
    sl.Add('  begin');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''【井字棋】平局！棋盘：'' + BoardText + ''。'');');
    sl.Add('    Exit;');
    sl.Add('  end;');
    sl.Add('  ai := AIPick;');
    sl.Add('  if ai > 0 then PutCell(ai, ''O'');');
    sl.Add('  if Winner(''O'') then');
    sl.Add('  begin');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''【井字棋】AI 赢了。棋盘：'' + BoardText + ''。'');');
    sl.Add('    Exit;');
    sl.Add('  end;');
    sl.Add('  if BoardFull then');
    sl.Add('  begin');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''【井字棋】平局！棋盘：'' + BoardText + ''。'');');
    sl.Add('    Exit;');
    sl.Add('  end;');
    sl.Add('  Game.InterfaceEngine.PostTextInfo(''棋盘：'' + BoardText + ''。AI 已落子，轮到你：先选行。'');');
    sl.Add('  Game.InterfaceEngine.OpenMenu(RowMenu);');
    sl.Add('end;');
    sl.Add('');
    sl.AddStrings(f);
    Result := LinesToU8(sl);
  finally
    f.Free;
    h.Free;
    sl.Free;
  end;
end;

function BuildWhackScript(const AMenuID: string): UTF8String;
var
  sl, h, f: TStringList;
begin
  sl := TStringList.Create;
  h := ScriptHeader;
  f := ScriptFooter;
  try
    sl.Assign(h);
    sl.Add('function HoleOf(Rd : Integer) : string;');
    sl.Add('begin');
    sl.Add('  case Rd of');
    sl.Add('    1: Result := ''B'';');
    sl.Add('    2: Result := ''A'';');
    sl.Add('    3: Result := ''C'';');
    sl.Add('    4: Result := ''C'';');
    sl.Add('    5: Result := ''A'';');
    sl.Add('    6: Result := ''B'';');
    sl.Add('  else');
    sl.Add('    Result := ''A'';');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function MenuOf(N : Integer) : string;');
    sl.Add('begin');
    sl.Add('  Result := ''' + AMenuID + ''' + ''_q'' + IntToStr(N);');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure StartGame;');
    sl.Add('begin');
    sl.Add('  UVSet(Node.UserVariants, ''rd'', 1);');
    sl.Add('  UVSet(Node.UserVariants, ''sc'', 0);');
    sl.Add('  Game.InterfaceEngine.PostTextInfo(''【打地鼠】第 1 锤：请在弹出菜单里点击地鼠所在的洞口。'');');
    sl.Add('  Game.InterfaceEngine.OpenMenu(MenuOf(1));');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure InHere;');
    sl.Add('begin');
    sl.Add('  StartGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnMGRestart(UserData : Variant);');
    sl.Add('begin');
    sl.Add('  StartGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnMenuClick(UserData : Variant);');
    sl.Add('var');
    sl.Add('  rd, sc : Integer;');
    sl.Add('  pick, hole : string;');
    sl.Add('begin');
    sl.Add('  rd := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''rd'')));');
    sl.Add('  sc := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''sc'')));');
    sl.Add('  pick := NMVarToStr(UserData);');
    sl.Add('  hole := HoleOf(rd);');
    sl.Add('  if pick = hole then');
    sl.Add('  begin');
    sl.Add('    sc := sc + 1;');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''✔ 打中了！地鼠在 '' + hole + '' 号洞口，当前得分 '' + IntToStr(sc) + ''。'');');
    sl.Add('  end');
    sl.Add('  else');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''✘ 扑空了！地鼠在 '' + hole + '' 号洞口，你点了 '' + pick + ''，当前得分 '' + IntToStr(sc) + ''。'');');
    sl.Add('  UVSet(Node.UserVariants, ''sc'', sc);');
    sl.Add('  if rd >= 6 then');
    sl.Add('  begin');
    sl.Add('    UVSet(Node.UserVariants, ''rd'', 0);');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''【打地鼠】6 次机会结束，最终得分 '' + IntToStr(sc) + '' / 6。'');');
    sl.Add('  end');
    sl.Add('  else');
    sl.Add('  begin');
    sl.Add('    rd := rd + 1;');
    sl.Add('    UVSet(Node.UserVariants, ''rd'', rd);');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''第 '' + IntToStr(rd) + '' 锤：请在弹出菜单里点击地鼠所在的洞口。'');');
    sl.Add('    Game.InterfaceEngine.OpenMenu(MenuOf(rd));');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.AddStrings(f);
    Result := LinesToU8(sl);
  finally
    f.Free;
    h.Free;
    sl.Free;
  end;
end;

function BuildRPSScript(const AMenuID: string): UTF8String;
var
  sl, h, f: TStringList;
begin
  sl := TStringList.Create;
  h := ScriptHeader;
  f := ScriptFooter;
  try
    sl.Assign(h);
    sl.Add('function OppOf(Rd : Integer) : string;');
    sl.Add('begin');
    sl.Add('  case Rd of');
    sl.Add('    1: Result := ''rock'';');
    sl.Add('    2: Result := ''paper'';');
    sl.Add('    3: Result := ''scissors'';');
    sl.Add('  else');
    sl.Add('    Result := ''rock'';');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function NameOf(Key : string) : string;');
    sl.Add('begin');
    sl.Add('  if Key = ''rock'' then Result := ''石头''');
    sl.Add('  else if Key = ''scissors'' then Result := ''剪刀''');
    sl.Add('  else Result := ''布'';');
    sl.Add('end;');
    sl.Add('');
    sl.Add('function MenuOf(N : Integer) : string;');
    sl.Add('begin');
    sl.Add('  Result := ''' + AMenuID + ''' + ''_q'' + IntToStr(N);');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure StartGame;');
    sl.Add('begin');
    sl.Add('  UVSet(Node.UserVariants, ''rd'', 1);');
    sl.Add('  UVSet(Node.UserVariants, ''win'', 0);');
    sl.Add('  UVSet(Node.UserVariants, ''lose'', 0);');
    sl.Add('  Game.InterfaceEngine.PostTextInfo(''【石头剪刀布】第 1 局开始，三局两胜。请选择你的出拳。'');');
    sl.Add('  Game.InterfaceEngine.OpenMenu(MenuOf(1));');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure InHere;');
    sl.Add('begin');
    sl.Add('  StartGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnMGRestart(UserData : Variant);');
    sl.Add('begin');
    sl.Add('  StartGame;');
    sl.Add('end;');
    sl.Add('');
    sl.Add('procedure OnMenuClick(UserData : Variant);');
    sl.Add('var');
    sl.Add('  rd, wins, loses : Integer;');
    sl.Add('  pick, opp : string;');
    sl.Add('begin');
    sl.Add('  rd := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''rd'')));');
    sl.Add('  wins := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''win'')));');
    sl.Add('  loses := StrToInt(NMVarToStr(UVGet(Node.UserVariants, ''lose'')));');
    sl.Add('  pick := NMVarToStr(UserData);');
    sl.Add('  opp := OppOf(rd);');
    sl.Add('  if pick = opp then');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''平局：你出 '' + NameOf(pick) + ''，对手也出 '' + NameOf(opp) + ''。'')');
    sl.Add('  else if ((pick = ''rock'') and (opp = ''scissors'')) or ((pick = ''scissors'') and (opp = ''paper'')) or ((pick = ''paper'') and (opp = ''rock'')) then');
    sl.Add('  begin');
    sl.Add('    wins := wins + 1;');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''✔ 你赢了本局：'' + NameOf(pick) + '' 胜 '' + NameOf(opp) + ''。'');');
    sl.Add('  end');
    sl.Add('  else');
    sl.Add('  begin');
    sl.Add('    loses := loses + 1;');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''✘ 你输了本局：'' + NameOf(pick) + '' 负于 '' + NameOf(opp) + ''。'');');
    sl.Add('  end;');
    sl.Add('  UVSet(Node.UserVariants, ''win'', wins);');
    sl.Add('  UVSet(Node.UserVariants, ''lose'', loses);');
    sl.Add('  if (wins >= 2) or (loses >= 2) or (rd >= 3) then');
    sl.Add('  begin');
    sl.Add('    UVSet(Node.UserVariants, ''rd'', 0);');
    sl.Add('    if wins > loses then');
    sl.Add('      Game.InterfaceEngine.PostTextInfo(''【石头剪刀布】三局两胜，你以 '' + IntToStr(wins) + '' : '' + IntToStr(loses) + '' 获胜！'')');
    sl.Add('    else if loses > wins then');
    sl.Add('      Game.InterfaceEngine.PostTextInfo(''【石头剪刀布】三局两胜，你以 '' + IntToStr(wins) + '' : '' + IntToStr(loses) + '' 落败。'')');
    sl.Add('    else');
    sl.Add('      Game.InterfaceEngine.PostTextInfo(''【石头剪刀布】三局战平 '' + IntToStr(wins) + '' : '' + IntToStr(loses) + ''。'');');
    sl.Add('  end');
    sl.Add('  else');
    sl.Add('  begin');
    sl.Add('    rd := rd + 1;');
    sl.Add('    UVSet(Node.UserVariants, ''rd'', rd);');
    sl.Add('    Game.InterfaceEngine.PostTextInfo(''第 '' + IntToStr(rd) + '' 局开始，请选择你的出拳。'');');
    sl.Add('    Game.InterfaceEngine.OpenMenu(MenuOf(rd));');
    sl.Add('  end;');
    sl.Add('end;');
    sl.Add('');
    sl.AddStrings(f);
    Result := LinesToU8(sl);
  finally
    f.Free;
    h.Free;
    sl.Free;
  end;
end;

function BuildMiniGameScript(AIndex: Integer; const AMenuID: string): UTF8String;
begin
  case AIndex of
    0: Result := BuildClickNumberScript(AMenuID);
    1: Result := BuildGuessNumberScript(AMenuID);
    2: Result := BuildMathScript(AMenuID);
    3: Result := BuildRiddleScript(AMenuID);
    4: Result := BuildTicTacToeScript(AMenuID);
    5: Result := BuildWhackScript(AMenuID);
    6: Result := BuildRPSScript(AMenuID);
  else
    Result := '';
  end;
end;

function InsertMiniGameTemplateEx(AProject: TV2Project; AIndex: Integer;
  const AEntryScenePath, AReturnPath, AEntryText: string; AAddEntry: Boolean;
  out ANewNode: TV2Node; out AInfo: string): Boolean;
var
  s: TMiniGameTemplateSpec;
  mid, path, exitPath, entryText: string;
  menuTitle, menuSubtitle: string;
begin
  Result := False;
  ANewNode := nil;
  AInfo := '';
  if (AProject = nil) or (AIndex < 0) or (AIndex >= MiniGameTemplateCount) then
  begin
    AInfo := '无效的小游戏模板序号。';
    Exit;
  end;
  s := MiniGameTemplateSpecAt(AIndex);
  mid := UniqueId(AProject, 'menu_mg_', s.Key, False);
  BuildMiniGameMenu(AProject, U8(mid), AIndex, menuTitle, menuSubtitle);

  ANewNode := CreateSceneNode(AProject, U8('小游戏 · ' + s.Title));
  ANewNode.OriginText.Add(U8('【小游戏模板】' + s.Title));
  ANewNode.OriginText.Add(U8(s.Summary));
  ANewNode.OriginText.Add(U8('进入本章后自动弹出第一题；每题都有明确题干、固定答案按钮和默认值，限时未选会自动采用默认值并提示；本模板 60 秒总时限，到点自动返回出发场景。'));
  if AIndex = 4 then
    ANewNode.Menu := U8(mid + '_row')
  else
    ANewNode.Menu := U8(mid + '_q1');
  ANewNode.Script.Active := True;
  ANewNode.Script.Style := 'pascal';
  SetScriptCode(ANewNode.Script, BuildMiniGameScript(AIndex, mid));

  AddReplaySub(AProject, ANewNode, '重新打开小游戏', '重新进入本小游戏章节并重置本局。', SubReplayScript);
  exitPath := ResolveExitPath(AProject, AEntryScenePath, AReturnPath, ANewNode);
  ANewNode.TimeoutSeconds := 60;
  ANewNode.TimeoutJump := U8(exitPath);
  ANewNode.TimeoutText := U8('【限时结束】小游戏模板已到 60 秒总时限，自动返回出发场景。');
  AddJumpSub(AProject, ANewNode, '结束小游戏 · 返回', '结束本小游戏章节，返回出发场景。',
    exitPath, SubReplayScript);
  if AAddEntry then
  begin
    entryText := AEntryText;
    if entryText = '' then entryText := '小游戏 · ' + s.Title;
    AttachEntryChoice(AProject, AEntryScenePath, entryText, s.Summary, '0:' + IntToStr(ANewNode.ID));
  end;

  path := '0:' + IntToStr(ANewNode.ID);
  AInfo := '已插入小游戏模板“' + s.Title + '”：子菜单 ' + mid + '，小游戏章节 ' + path +
    '；含“重新打开小游戏”“结束小游戏 · 返回”（→ ' + exitPath + '）' +
    IfThen(AAddEntry and (AEntryScenePath <> ''), '，并在入口 ' + AEntryScenePath + ' 添加了入口按钮。', '。');
  Result := True;
end;

function InsertMiniGameTemplate(AProject: TV2Project; AIndex: Integer;
  out ANewNode: TV2Node; out AInfo: string): Boolean;
begin
  Result := InsertMiniGameTemplateEx(AProject, AIndex, '', '', '', False, ANewNode, AInfo);
end;

procedure BuildInteractionMenu(AProject: TV2Project; const AMenuID: UTF8String;
  AIndex: Integer; out ATitle, ASubtitle: string);
var
  m: TV2MenuDef;
  it: TV2MenuItem;

  procedure AddChoice(const AText, AValue, ADetail: string);
  begin
    AddMenuCallbackItem(m, AText, 'OnInteractAsk', AValue, ADetail);
  end;

begin
  m := AProject.AddMenu(AMenuID);
  if AIndex = 0 then
  begin
    ATitle := '即时响应 · 打听消息';
    ASubtitle := '点一项询问，立刻得到回应；可继续询问，或告辞收起子菜单。';
    AddChoice('打听山路小贼', 'a', '询问山路上的动静');
    AddChoice('打听古井传闻', 'b', '询问附近古井的传闻');
    AddChoice('打听本地说书', 'c', '听一段本地风物');
  end
  else
  begin
    ATitle := '即时响应 · 奇遇抉择';
    ASubtitle := '三个抉择各有即时结果；可以再选，也可以告辞离开。';
    AddChoice('上前相助', 'a', '出手帮助遇到麻烦的人');
    AddChoice('静观其变', 'b', '先站在一旁看清楚局势');
    AddChoice('上前询问', 'c', '向围观的人打听来龙去脉');
  end;
  m.Title := U8(ATitle);
  m.Subtitle := U8(ASubtitle);
  it := m.AddItem;
  it.ID := U8('close');
  it.Text := U8('告辞离开');
  it.Detail := U8('收起子菜单，回到当前互动场景；之后可点“结束互动 · 返回”离开。');
  it.Action := 'close';
end;

function BuildInteractionScript(AIndex: Integer; const AMenuID: string): UTF8String;
var
  sl, h, f: TStringList;

  procedure Add(const S: string);
  begin
    sl.Add(S);
  end;

begin
  sl := TStringList.Create;
  h := ScriptHeader;
  f := ScriptFooter;
  try
    sl.Assign(h);
    Add('procedure OnInteractAsk(UserData : Variant);');
    Add('var');
    Add('  key : string;');
    Add('begin');
    Add('  key := NMVarToStr(UserData);');
    if AIndex = 0 then
    begin
      Add('  if key = ''a'' then');
      Add('  begin');
      Add('    Game.InterfaceEngine.PostTextInfo(''【打听消息】对方压低声音：“山道近来有一伙小贼出没，专挑单身过路的客人下手，若要出城务必结伴而行。”'');');
      Add('  end');
      Add('  else if key = ''b'' then');
      Add('  begin');
      Add('    Game.InterfaceEngine.PostTextInfo(''【古井传闻】“往北走有口老井，夜里常泛幽光。村里人说井底藏着旧年的故事，胆大的才敢去看。”'');');
      Add('  end');
      Add('  else');
      Add('  begin');
      Add('    Game.InterfaceEngine.PostTextInfo(''【风物闲谈】“本地说书先生每晚都在客栈开讲，江湖轶事、奇闻怪谈，听一段也算没白来。”'');');
      Add('  end;');
    end
    else
    begin
      Add('  if key = ''a'' then');
      Add('  begin');
      Add('    Game.InterfaceEngine.PostTextInfo(''【上前相助】你拨开人群伸手相助，对方连声道谢，围观的人也纷纷叫好。'');');
      Add('  end');
      Add('  else if key = ''b'' then');
      Add('  begin');
      Add('    Game.InterfaceEngine.PostTextInfo(''【静观其变】你按剑立在人群外，把局势看得更清楚了，心里已有计较。'');');
      Add('  end');
      Add('  else');
      Add('  begin');
      Add('    Game.InterfaceEngine.PostTextInfo(''【上前询问】围观的人七嘴八舌地讲起缘由，你很快听出了其中的关键。'');');
      Add('  end;');
    end;
    Add('  Game.InterfaceEngine.OpenMenu(''' + AMenuID + ''');');
    Add('end;');
    Add('');
    Add('procedure InHere;');
    Add('begin');
    Add('  Game.InterfaceEngine.PostTextInfo(''【即时响应模板】点下方入口按钮会立刻弹出子菜单。'');');
    Add('  Game.InterfaceEngine.PostTextInfo(''子菜单里每选一项都会立刻给出回应；点“告辞离开”收起菜单，再点“结束互动 · 返回”回到出发场景。'');');
    Add('  Game.InterfaceEngine.OpenMenu(''' + AMenuID + ''');');
    Add('end;');
    Add('');
    sl.AddStrings(f);
    Result := LinesToU8(sl);
  finally
    f.Free;
    h.Free;
    sl.Free;
  end;
end;

function InsertInteractionTemplateEx(AProject: TV2Project; AIndex: Integer;
  const AEntryScenePath, AReturnPath, AEntryText: string; AAddEntry: Boolean;
  out ANewNode: TV2Node; out AInfo: string): Boolean;
var
  s: TInteractionTemplateSpec;
  mid, path, exitPath, entryText, menuTitle, menuSubtitle: string;
begin
  Result := False;
  ANewNode := nil;
  AInfo := '';
  if (AProject = nil) or (AIndex < 0) or (AIndex >= InteractionTemplateCount) then
  begin
    AInfo := '无效的交互模板序号。';
    Exit;
  end;
  s := InteractionTemplateSpecAt(AIndex);
  mid := UniqueId(AProject, 'tpl_interact_', s.Key, False);
  BuildInteractionMenu(AProject, U8(mid), AIndex, menuTitle, menuSubtitle);

  ANewNode := CreateSceneNode(AProject, U8('交互模板 · ' + s.Title));
  ANewNode.OriginText.Add(U8('【交互模板】' + s.Title));
  ANewNode.OriginText.Add(U8(s.Intro));
  ANewNode.OriginText.Add(U8(s.Summary));
  ANewNode.Menu := U8(mid);
  ANewNode.Script.Active := True;
  ANewNode.Script.Style := 'pascal';
  SetScriptCode(ANewNode.Script, BuildInteractionScript(AIndex, mid));

  path := '0:' + IntToStr(ANewNode.ID);
  exitPath := ResolveExitPath(AProject, AEntryScenePath, AReturnPath, ANewNode);
  AddJumpSub(AProject, ANewNode, '结束互动 · 返回', '结束本互动章节，返回出发场景。',
    exitPath, SubReplayScript);
  if AAddEntry then
  begin
    entryText := AEntryText;
    if entryText = '' then entryText := s.Title;
    AttachEntryChoice(AProject, AEntryScenePath, entryText, s.Summary, path);
  end;

  AInfo := '已插入交互模板“' + s.Title + '”：子菜单 ' + mid + '，互动章节 ' + path +
    '；进入即弹出子菜单并即时回应，含“结束互动 · 返回”（→ ' + exitPath + '）' +
    IfThen(AAddEntry and (AEntryScenePath <> ''), '，并在入口 ' + AEntryScenePath + ' 添加了入口按钮。', '。');
  Result := True;
end;

end.