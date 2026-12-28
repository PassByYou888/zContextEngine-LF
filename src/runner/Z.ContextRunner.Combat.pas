{ Deterministic combat simulation engine for zContextEngine rich interaction
  extensions. Pure Pascal, shared by the headless session, LCL runner and Web.

  Three modes:
    duel     - classic turn-based duel (attack / skill / guard / heal / flee)
    tactical - intent-reading technique duel (break / block / rush / rest)
    quick    - auto-resolved simulation with three tactical postures

  The engine is purely data/state: UI layers read Side fields, ActionList and
  Log and send action ids back through TContextRunnerSession.BattleAction. }

unit Z.ContextRunner.Combat;

{$mode delphi}{$H+}
{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Math;

type
  TCombatMode = (cmDuel, cmTactical, cmQuick);
  TCombatResult = (crNone, crWin, crLose, crFlee);

  TCombatActionInfo = class
  public
    ID: string;
    Text: string;
    Detail: string;
    Enabled: Boolean;
    Sound: string;
  end;

  TCombatSideState = class
  public
    Name: string;
    Title: string;
    Icon: string;
    MaxHp: Integer;
    Hp: Integer;
    MaxQi: Integer;
    Qi: Integer;
    Atk: Integer;
    Def: Integer;
    Speed: Integer;
    Crit: Integer;
    Guard: Boolean;
    Stunned: Boolean;
    Status: string;
    Intent: string;
    IntentText: string;
    IntentDetail: string;
    constructor Create;
    function HpPercent: Integer;
  end;

  TCombatLogEntry = class
  public
    Round: Integer;
    Kind: string;
    Text: string;
    constructor Create(ARound: Integer; const AKind, AText: string);
  end;

  TCombatEngine = class
  private
    FRng: Cardinal;
    FActive: Boolean;
    FFinished: Boolean;
    FOutcome: TCombatResult;
    FActions: TList;
    FLog: TList;
    FLastActionID: string;
    FLastActionKind: string;
    procedure ClearActions;
    procedure RebuildActions;
    function AddAction(const AID, AText, ADetail, ASound: string; AEnabled: Boolean): TCombatActionInfo;
    procedure AddLog(const AText, AKind: string);
    function NextRand(ALo, AHi: Integer): Integer;
    function Chance(APercent: Integer): Boolean;
    function CalcDamage(AAttack, ADefense: Integer; AMult: Double; ACritChance: Integer; out ACrit: Boolean): Integer;
    procedure RefreshStatus;
    procedure SetOutcome(AResult: TCombatResult);
    procedure PickTacticalIntent;
    procedure ResolveDuel(const AAction: string);
    procedure ResolveTactical(const AAction: string);
    procedure ResolveQuick(const AAction: string);
    function EnemyStrike(AMult: Double; ACanGuard: Boolean): Integer;
    procedure EndRoundCommon;
    function CheckTimeout: Boolean;
    function LastLogKind: string;
  public
    ID: string;
    Title: string;
    Description: string;
    Intro: string;
    ModeKey: string;
    Mode: TCombatMode;
    ModeName: string;
    SeedValue: Integer;
    MaxRounds: Integer;
    AllowFlee: Boolean;
    WinText: string;
    LoseText: string;
    FleeText: string;
    WinCallback: string;
    LoseCallback: string;
    FleeCallback: string;
    Round: Integer;
    Turn: Integer;
    Player: TCombatSideState;
    Enemy: TCombatSideState;
    constructor Create;
    destructor Destroy; override;
    procedure Start;
    function DoAction(const AActionID: string): Boolean;
    procedure ForceTimeoutFinish; // safety cutscene exit when the total timer expires
    function ActionCount: Integer;
    function ActionAt(AIndex: Integer): TCombatActionInfo;
    function LogCount: Integer;
    function LogAt(AIndex: Integer): TCombatLogEntry;
    function PhaseText: string;
    function OutcomeText: string;
    property Active: Boolean read FActive;
    property Finished: Boolean read FFinished;
    property Outcome: TCombatResult read FOutcome;
    property LastActionID: string read FLastActionID;
    property LastActionKind: string read FLastActionKind;
  end;

function ParseCombatMode(const AKey: string): TCombatMode;
function CombatModeKey(AMode: TCombatMode): string;
function CombatModeName(AMode: TCombatMode): string;

implementation

function L(const s: UTF8String): string;
begin
  SetLength(Result, Length(s));
  if Length(s) > 0 then Move(s[1], Result[1], Length(s));
end;

function ParseCombatMode(const AKey: string): TCombatMode;
begin
  if SameText(AKey, 'tactical') then
    Result := cmTactical
  else if SameText(AKey, 'quick') then
    Result := cmQuick
  else
    Result := cmDuel;
end;

function CombatModeKey(AMode: TCombatMode): string;
begin
  case AMode of
    cmTactical: Result := 'tactical';
    cmQuick: Result := 'quick';
  else
    Result := 'duel';
  end;
end;

function CombatModeName(AMode: TCombatMode): string;
begin
  case AMode of
    cmTactical: Result := L('见招拆招');
    cmQuick: Result := L('快速推演');
  else
    Result := L('回合对决');
  end;
end;

constructor TCombatSideState.Create;
begin
  inherited Create;
  Name := '';
  Title := '';
  Icon := '';
  MaxHp := 100;
  Hp := 100;
  MaxQi := 60;
  Qi := 60;
  Atk := 12;
  Def := 4;
  Speed := 10;
  Crit := 8;
  Guard := False;
  Stunned := False;
  Status := '';
  Intent := '';
  IntentText := '';
  IntentDetail := '';
end;

function TCombatSideState.HpPercent: Integer;
begin
  if MaxHp <= 0 then
    Exit(0);
  Result := (Hp * 100) div MaxHp;
  if Result < 0 then Result := 0;
  if Result > 100 then Result := 100;
end;

constructor TCombatLogEntry.Create(ARound: Integer; const AKind, AText: string);
begin
  inherited Create;
  Round := ARound;
  Kind := AKind;
  Text := AText;
end;

constructor TCombatEngine.Create;
begin
  inherited Create;
  Player := TCombatSideState.Create;
  Enemy := TCombatSideState.Create;
  FActions := TList.Create;
  FLog := TList.Create;
  FActive := False;
  FFinished := False;
  FOutcome := crNone;
  FLastActionID := '';
  FLastActionKind := '';
  ID := '';
  Title := '';
  Description := '';
  Intro := '';
  ModeKey := 'duel';
  Mode := cmDuel;
  ModeName := L('回合对决');
  SeedValue := 20261228;
  MaxRounds := 30;
  AllowFlee := True;
  WinText := '';
  LoseText := '';
  FleeText := '';
  WinCallback := '';
  LoseCallback := '';
  FleeCallback := '';
  Round := 1;
  Turn := 0;
end;

destructor TCombatEngine.Destroy;
begin
  ClearActions;
  FActions.Free;
  while FLog.Count > 0 do
  begin
    TCombatLogEntry(FLog[0]).Free;
    FLog.Delete(0);
  end;
  FLog.Free;
  Player.Free;
  Enemy.Free;
  inherited Destroy;
end;

procedure TCombatEngine.ClearActions;
begin
  while FActions.Count > 0 do
  begin
    TCombatActionInfo(FActions[0]).Free;
    FActions.Delete(0);
  end;
end;

function TCombatEngine.AddAction(const AID, AText, ADetail, ASound: string; AEnabled: Boolean): TCombatActionInfo;
begin
  Result := TCombatActionInfo.Create;
  Result.ID := AID;
  Result.Text := AText;
  Result.Detail := ADetail;
  Result.Enabled := AEnabled;
  Result.Sound := ASound;
  FActions.Add(Result);
end;

procedure TCombatEngine.RebuildActions;
begin
  ClearActions;
  if not FActive then Exit;
  if FFinished then
  begin
    AddAction('close', L('收剑离场'), L('关闭战斗界面，继续江湖行程。'), 'click', True);
    Exit;
  end;
  case Mode of
    cmDuel:
      begin
        AddAction('attack', L('出剑 · 普攻'), L('稳扎稳打的一击，造成基础伤害。'), 'sword', True);
        AddAction('skill', L('绝招 · 破风式'), L('消耗 20 内力，造成 1.8 倍伤害，暴击率提高。'), 'skill', Player.Qi >= 20);
        AddAction('guard', L('守势'), L('本回合承受的伤害降低 70%，并回复 10 点内力。'), 'guard', True);
        AddAction('heal', L('调息'), L('消耗 15 内力，回复 25% 气血。'), 'heal', (Player.Qi >= 15) and (Player.Hp < Player.MaxHp));
        if AllowFlee then
          AddAction('flee', L('抽身撤退'), L('约五成把握脱离战斗；失败会被对手追击。'), 'flee', True);
      end;
    cmTactical:
      begin
        AddAction('break', L('破招'), L('克制【蓄力】：打断并重创；对【重击】会被反击。'), 'sword', True);
        AddAction('block', L('格挡'), L('克制【重击】：卸力后反击；对【蓄力】只受轻伤。'), 'guard', True);
        AddAction('rush', L('抢攻'), L('克制【扰心】与【守势】：打断或破防；对蓄力重击不利。'), 'sword', True);
        AddAction('rest', L('养气'), L('回复 25 内力；本回合受到的伤害减半，但无法反击。'), 'heal', True);
        if AllowFlee then
          AddAction('flee', L('抽身撤退'), L('约五成把握脱离战斗；失败会露出破绽。'), 'flee', True);
      end;
    cmQuick:
      begin
        AddAction('steady', L('稳健推演'), L('以守为主自动推演整场：伤害略低，承伤更低。'), 'guard', True);
        AddAction('bold', L('强攻推演'), L('以攻为主自动推演整场：伤害更高，承伤略高。'), 'sword', True);
        AddAction('desperate', L('搏命推演'), L('险中求胜自动推演整场：残血时威力大增，承伤也高。'), 'skill', True);
        if AllowFlee then
          AddAction('flee', L('抽身撤退'), L('放弃推演，直接脱离战斗。'), 'flee', True);
      end;
  end;
end;

function TCombatEngine.ActionCount: Integer;
begin
  Result := FActions.Count;
end;

function TCombatEngine.ActionAt(AIndex: Integer): TCombatActionInfo;
begin
  if (AIndex < 0) or (AIndex >= FActions.Count) then
    Result := nil
  else
    Result := TCombatActionInfo(FActions[AIndex]);
end;

function TCombatEngine.LogCount: Integer;
begin
  Result := FLog.Count;
end;

function TCombatEngine.LogAt(AIndex: Integer): TCombatLogEntry;
begin
  if (AIndex < 0) or (AIndex >= FLog.Count) then
    Result := nil
  else
    Result := TCombatLogEntry(FLog[AIndex]);
end;

procedure TCombatEngine.AddLog(const AText, AKind: string);
begin
  if Trim(AText) = '' then Exit;
  FLog.Add(TCombatLogEntry.Create(Round, AKind, AText));
  while FLog.Count > 160 do
  begin
    TCombatLogEntry(FLog[0]).Free;
    FLog.Delete(0);
  end;
end;

function TCombatEngine.NextRand(ALo, AHi: Integer): Integer;
begin
  FRng := FRng * 1103515245 + 12345;
  if AHi < ALo then
    Exit(ALo);
  Result := ALo + Integer(((FRng shr 16) and $7FFF) mod Cardinal(AHi - ALo + 1));
end;

function TCombatEngine.Chance(APercent: Integer): Boolean;
begin
  Result := NextRand(1, 100) <= APercent;
end;

function TCombatEngine.CalcDamage(AAttack, ADefense: Integer; AMult: Double; ACritChance: Integer; out ACrit: Boolean): Integer;
var
  base, variance: Double;
begin
  base := AAttack * AMult - ADefense * 0.45;
  if base < 2 then base := 2;
  variance := 0.90 + NextRand(0, 20) / 100.0;
  Result := System.Round(base * variance);
  ACrit := Chance(ACritChance);
  if ACrit then
    Result := System.Round(Result * 1.5);
  if Result < 1 then Result := 1;
end;

procedure TCombatEngine.RefreshStatus;
begin
  Player.Status := '';
  if Player.Guard then Player.Status := L('守势');
  Enemy.Status := '';
  if Enemy.Stunned then Enemy.Status := L('破绽');
  if Enemy.Status = '' then
  begin
    if Player.Status = '' then
    begin
      // leave empty
    end;
  end;
end;

procedure TCombatEngine.PickTacticalIntent;
begin
  case NextRand(0, 3) of
    0: begin
      Enemy.Intent := 'charge';
      Enemy.IntentText := L('蓄力 · 重击');
      Enemy.IntentDetail := L('正在蓄积内力，下一击势大力沉——用【破招】打断。');
    end;
    1: begin
      Enemy.Intent := 'heavy';
      Enemy.IntentText := L('重击');
      Enemy.IntentDetail := L('蓄势待发的一击——用【格挡】卸力反击。');
    end;
    2: begin
      Enemy.Intent := 'guard';
      Enemy.IntentText := L('守势');
      Enemy.IntentDetail := L('收紧门户——用【抢攻】破防。');
    end;
  else
    begin
      Enemy.Intent := 'disturb';
      Enemy.IntentText := L('扰心');
      Enemy.IntentDetail := L('以言语乱你心神——用【抢攻】抢白打断，或【养气】稳心。');
    end;
  end;
end;

procedure TCombatEngine.SetOutcome(AResult: TCombatResult);
var
  txt: string;
begin
  FOutcome := AResult;
  FFinished := True;
  case AResult of
    crWin:
      begin
        if WinText <> '' then txt := WinText else txt := L('你击败了') + Enemy.Name + L('！');
        AddLog(txt, 'win');
      end;
    crLose:
      begin
        if LoseText <> '' then txt := LoseText else txt := L('你败给了') + Enemy.Name + L('……');
        AddLog(txt, 'lose');
      end;
    crFlee:
      begin
        if FleeText <> '' then txt := FleeText else txt := L('你抽身退出了战斗。');
        AddLog(txt, 'flee');
      end;
  end;
  RefreshStatus;
  RebuildActions;
end;

function TCombatEngine.PhaseText: string;
begin
  if not FActive then Exit('');
  if FFinished then Exit(L('战斗结束'));
  case Mode of
    cmQuick: Result := L('选择推演策略');
    cmTactical: Result := L('第 ') + IntToStr(Round) + L(' 回合 · 见招拆招');
    cmDuel: Result := L('第 ') + IntToStr(Round) + L(' 回合 · 你的回合');
  end;
end;

function TCombatEngine.OutcomeText: string;
begin
  case FOutcome of
    crWin: Result := WinText;
    crLose: Result := LoseText;
    crFlee: Result := FleeText;
  else
    Result := '';
  end;
  if Result = '' then
    case FOutcome of
      crWin: Result := L('胜利');
      crLose: Result := L('落败');
      crFlee: Result := L('撤退');
    end;
end;

function TCombatEngine.LastLogKind: string;
begin
  if FLog.Count > 0 then
    Result := TCombatLogEntry(FLog[FLog.Count - 1]).Kind
  else
    Result := '';
end;

procedure TCombatEngine.Start;
begin
  ClearActions;
  while FLog.Count > 0 do
  begin
    TCombatLogEntry(FLog[0]).Free;
    FLog.Delete(0);
  end;
  ModeKey := LowerCase(ModeKey);
  Mode := ParseCombatMode(ModeKey);
  ModeName := CombatModeName(Mode);
  if SeedValue = 0 then SeedValue := 20261228;
  FRng := Cardinal(SeedValue);
  if MaxRounds <= 0 then MaxRounds := 30;
  FActive := True;
  FFinished := False;
  FOutcome := crNone;
  FLastActionID := '';
  FLastActionKind := '';
  Round := 1;
  Turn := 0;
  Player.Guard := False;
  Player.Stunned := False;
  Enemy.Guard := False;
  Enemy.Stunned := False;
  Player.Intent := '';
  Player.IntentText := '';
  Player.IntentDetail := '';
  Enemy.Intent := '';
  Enemy.IntentText := '';
  Enemy.IntentDetail := '';
  if Intro <> '' then
    AddLog(Intro, 'intro');
  AddLog(L('战斗开始：') + Player.Name + L(' 对阵 ') + Enemy.Name + L('（') + ModeName + L('）'), 'start');
  if Mode = cmTactical then
    PickTacticalIntent;
  RefreshStatus;
  RebuildActions;
end;

function TCombatEngine.EnemyStrike(AMult: Double; ACanGuard: Boolean): Integer;
var
  crit: Boolean;
  dmg: Integer;
begin
  crit := False;
  dmg := CalcDamage(Enemy.Atk, Player.Def, AMult, Enemy.Crit, crit);
  if ACanGuard and Player.Guard then
    dmg := System.Round(dmg * 0.30);
  if dmg < 1 then dmg := 1;
  Player.Hp := Player.Hp - dmg;
  if Player.Hp < 0 then Player.Hp := 0;
  if crit then
    AddLog(Enemy.Name + L(' 击中你，造成 ') + IntToStr(dmg) + L(' 点伤害（暴击）！'), 'enemy_crit')
  else
    AddLog(Enemy.Name + L(' 击中你，造成 ') + IntToStr(dmg) + L(' 点伤害。'), 'enemy_hit');
  Result := dmg;
end;

procedure TCombatEngine.EndRoundCommon;
begin
  Player.Guard := False;
  Enemy.Guard := False;
  Enemy.Stunned := False;
  Inc(Round);
  if Mode = cmTactical then
    PickTacticalIntent;
  RefreshStatus;
  RebuildActions;
end;

function TCombatEngine.CheckTimeout: Boolean;
var
  pp, ep: Integer;
begin
  Result := False;
  if (FActive) and (not FFinished) and (Round > MaxRounds) then
  begin
    pp := Player.HpPercent;
    ep := Enemy.HpPercent;
    if pp > ep then
      SetOutcome(crWin)
    else if pp < ep then
      SetOutcome(crLose)
    else
    begin
      // tie: player survives if still standing, treat as narrow win
      SetOutcome(crWin);
    end;
    Result := True;
  end;
end;

procedure TCombatEngine.ResolveDuel(const AAction: string);
var
  crit: Boolean;
  dmg, heal, roll: Integer;
  enemyHealed: Boolean;
begin
  Player.Guard := False;
  if AAction = 'attack' then
  begin
    dmg := CalcDamage(Player.Atk, Enemy.Def, 1.0, Player.Crit, crit);
    Enemy.Hp := Enemy.Hp - dmg;
    if Enemy.Hp < 0 then Enemy.Hp := 0;
    if crit then
      AddLog(L('你使出普攻，暴击 ') + Enemy.Name + L('，造成 ') + IntToStr(dmg) + L(' 点伤害！'), 'crit')
    else
      AddLog(L('你使出普攻，对 ') + Enemy.Name + L(' 造成 ') + IntToStr(dmg) + L(' 点伤害。'), 'hit');
  end
  else if AAction = 'skill' then
  begin
    if Player.Qi < 20 then
    begin
      AddLog(L('内力不足，绝招未能使出。'), 'miss');
    end
    else
    begin
      Player.Qi := Player.Qi - 20;
      dmg := CalcDamage(Player.Atk, Enemy.Def, 1.8, Player.Crit + 12, crit);
      Enemy.Hp := Enemy.Hp - dmg;
      if Enemy.Hp < 0 then Enemy.Hp := 0;
      if crit then
        AddLog(L('绝招·破风式命中要害，暴击造成 ') + IntToStr(dmg) + L(' 点伤害！'), 'crit')
      else
        AddLog(L('绝招·破风式掠出剑光，造成 ') + IntToStr(dmg) + L(' 点伤害。'), 'skill');
    end;
  end
  else if AAction = 'guard' then
  begin
    Player.Guard := True;
    Player.Qi := Min(Player.MaxQi, Player.Qi + 10);
    AddLog(L('你横剑守住门户，准备卸开来招。'), 'guard');
  end
  else if AAction = 'heal' then
  begin
    if (Player.Qi >= 15) and (Player.Hp < Player.MaxHp) then
    begin
      Player.Qi := Player.Qi - 15;
      heal := System.Round(Player.MaxHp * 0.25);
      Player.Hp := Min(Player.MaxHp, Player.Hp + heal);
      AddLog(L('你退半步调息，回复 ') + IntToStr(heal) + L(' 点气血。'), 'heal');
    end
    else
      AddLog(L('此刻无法调息。'), 'miss');
  end
  else if AAction = 'flee' then
  begin
    if Chance(55) then
    begin
      SetOutcome(crFlee);
      Exit;
    end;
    AddLog(L('你想抽身，却被对手缠住。'), 'miss');
  end;

  if Enemy.Hp <= 0 then
  begin
    SetOutcome(crWin);
    Exit;
  end;

  // Enemy turn
  enemyHealed := False;
  if Enemy.Stunned then
  begin
    AddLog(Enemy.Name + L(' 门户未稳，无法出招。'), 'stun');
    Enemy.Stunned := False;
  end
  else
  begin
    roll := NextRand(1, 100);
    if (Enemy.Hp < Enemy.MaxHp * 35 div 100) and (Enemy.Qi >= 15) and (roll <= 40) then
    begin
      Enemy.Qi := Enemy.Qi - 15;
      heal := System.Round(Enemy.MaxHp * 0.20);
      Enemy.Hp := Min(Enemy.MaxHp, Enemy.Hp + heal);
      AddLog(Enemy.Name + L(' 退步调息，回复 ') + IntToStr(heal) + L(' 点气血。'), 'enemy_heal');
      enemyHealed := True;
    end
    else if (Enemy.Qi >= 20) and (roll > 65) then
    begin
      Enemy.Qi := Enemy.Qi - 20;
      AddLog(Enemy.Name + L(' 使出杀招！'), 'enemy_skill');
      EnemyStrike(1.55, True);
    end
    else
      EnemyStrike(1.0, True);
  end;
  if not enemyHealed then
    Enemy.Qi := Min(Enemy.MaxQi, Enemy.Qi + 5);
  Player.Qi := Min(Player.MaxQi, Player.Qi + 5);

  if Player.Hp <= 0 then
  begin
    SetOutcome(crLose);
    Exit;
  end;
  EndRoundCommon;
  if CheckTimeout then Exit;
end;

procedure TCombatEngine.ResolveTactical(const AAction: string);
var
  crit: Boolean;
  dmg: Integer;
  mult: Double;
  ti: string;
  struck: Boolean;
begin
  ti := Enemy.Intent;
  struck := False;
  Player.Guard := False;
  Enemy.Guard := False;

  if AAction = 'break' then
  begin
    if ti = 'charge' then
    begin
      mult := 1.65;
      dmg := CalcDamage(Player.Atk, Enemy.Def, mult, Player.Crit, crit);
      Enemy.Hp := Enemy.Hp - dmg;
      if Enemy.Hp < 0 then Enemy.Hp := 0;
      Enemy.Stunned := True;
      AddLog(L('【破招】抢先截断蓄力，重创 ') + Enemy.Name + L('：') + IntToStr(dmg) + L(' 点伤害！'), 'counter');
    end
    else if ti = 'guard' then
    begin
      AddLog(L('【破招】碰上对手守势，只占到一点便宜。'), 'weak')
    end
    else if ti = 'heavy' then
    begin
      AddLog(L('【破招】被对手重击压回，只能硬吃半招。'), 'miss');
      EnemyStrike(0.55, False);
      struck := True;
    end
    else
    begin
      Enemy.Qi := Max(0, Enemy.Qi - 0);
      Player.Qi := Max(0, Player.Qi - 8);
      AddLog(L('【破招】被对手言语扰心，内力滞了一滞。'), 'weak');
      EnemyStrike(0.40, False);
      struck := True;
    end;
  end
  else if AAction = 'block' then
  begin
    if ti = 'heavy' then
    begin
      AddLog(L('【格挡】稳稳卸开重击，顺势反震！'), 'counter');
      dmg := CalcDamage(Player.Atk, Enemy.Def, 0.70, Player.Crit, crit);
      Enemy.Hp := Enemy.Hp - dmg;
      if Enemy.Hp < 0 then Enemy.Hp := 0;
      AddLog(L('反震对 ') + Enemy.Name + L(' 造成 ') + IntToStr(dmg) + L(' 点伤害。'), 'hit');
    end
    else if ti = 'guard' then
    begin
      Player.Qi := Min(Player.MaxQi, Player.Qi + 10);
      AddLog(L('【格挡】与对手守势相持，你借机回复 10 点内力。'), 'guard');
    end
    else if ti = 'charge' then
    begin
      AddLog(L('【格挡】承受了蓄力冲击的余波。'), 'weak');
      EnemyStrike(0.25, False);
      struck := True;
    end
    else
    begin
      AddLog(L('【格挡】挡住了大半扰心之言，气势略损。'), 'weak');
      Player.Qi := Max(0, Player.Qi - 5);
      EnemyStrike(0.30, False);
      struck := True;
    end;
  end
  else if AAction = 'rush' then
  begin
    if ti = 'disturb' then
    begin
      dmg := CalcDamage(Player.Atk, Enemy.Def, 1.50, Player.Crit + 5, crit);
      Enemy.Hp := Enemy.Hp - dmg;
      if Enemy.Hp < 0 then Enemy.Hp := 0;
      AddLog(L('【抢攻】抢白打断了对手的扰心，造成 ') + IntToStr(dmg) + L(' 点伤害！'), 'counter');
    end
    else if ti = 'guard' then
    begin
      dmg := CalcDamage(Player.Atk, Enemy.Def, 1.0, Player.Crit, crit);
      Enemy.Hp := Enemy.Hp - dmg;
      if Enemy.Hp < 0 then Enemy.Hp := 0;
      Enemy.Guard := False;
      AddLog(L('【抢攻】趁守势未稳破门而入，造成 ') + IntToStr(dmg) + L(' 点伤害。'), 'hit');
    end
    else if ti = 'charge' then
    begin
      AddLog(L('【抢攻】贪进被蓄力迎面相撞！'), 'weak');
      EnemyStrike(0.90, False);
      struck := True;
    end
    else
    begin
      AddLog(L('【抢攻】撞上对手的重击锋芒，吃了暗亏。'), 'weak');
      EnemyStrike(0.70, False);
      struck := True;
    end;
  end
  else if AAction = 'rest' then
  begin
    Player.Qi := Min(Player.MaxQi, Player.Qi + 25);
    Player.Hp := Min(Player.MaxHp, Player.Hp + System.Round(Player.MaxHp * 0.05));
    Player.Guard := True;
    AddLog(L('【养气】吐纳回气，回复 25 点内力并稳住心神。'), 'heal');
    if ti = 'charge' then
    begin
      AddLog(L('对手的蓄力却已蓄满。'), 'weak');
      EnemyStrike(0.80, True); // guard halves^? strike uses guard 30%
      struck := True;
    end
    else if ti = 'heavy' then
    begin
      EnemyStrike(1.55, True);
      struck := True;
    end
    else if ti = 'guard' then
      AddLog(Enemy.Name + L(' 保持守势，没有出手。'), 'guard')
    else
    begin
      AddLog(Enemy.Name + L(' 的扰心被你的定力化去大半。'), 'weak');
      EnemyStrike(0.20, True);
      struck := True;
    end;
  end
  else if AAction = 'flee' then
  begin
    if Chance(55) then
    begin
      SetOutcome(crFlee);
      Exit;
    end;
    AddLog(L('你想抽身，却被对手截住去路，露出了破绽。'), 'miss');
    if ti = 'charge' then EnemyStrike(1.2, False)
    else if ti = 'heavy' then EnemyStrike(1.35, False)
    else EnemyStrike(0.8, False);
    struck := True;
  end;

  // Enemy acts according to intent if not already resolved by player's counter
  if (not struck) and (not Enemy.Stunned) and (Enemy.Hp > 0) then
  begin
    if ti = 'charge' then
    begin
      // if player didn't break/block properly, charge still lands late
      AddLog(Enemy.Name + L(' 蓄力迟迟没有出手，似在等待破绽。'), 'intent');
    end
    else if ti = 'heavy' then
    begin
      // handled by break/block paths; if rush/rest we did strike; for rest handled
      if (AAction <> 'rest') and (AAction <> 'run') then
        AddLog(Enemy.Name + L(' 的重击被身法闪开。'), 'intent');
    end
    else if ti = 'guard' then
    begin
      // no attack
    end
    else if ti = 'disturb' then
    begin
      if AAction = 'block' then
        EnemyStrike(0.30, False)
      else if AAction = 'rest' then
        EnemyStrike(0.20, True);
    end;
  end;

  if Enemy.Hp <= 0 then
  begin
    SetOutcome(crWin);
    Exit;
  end;
  if Player.Hp <= 0 then
  begin
    SetOutcome(crLose);
    Exit;
  end;
  Enemy.Stunned := False;
  Player.Qi := Min(Player.MaxQi, Player.Qi + 5);
  Enemy.Qi := Min(Enemy.MaxQi, Enemy.Qi + 5);
  EndRoundCommon;
  if CheckTimeout then Exit;
end;

procedure TCombatEngine.ResolveQuick(const AAction: string);
var
  dmgTaken, dmgDeal: Double;
  crit: Boolean;
  roundCount, d, eh: Integer;
  post: string;
begin
  if AAction = 'steady' then
  begin
    dmgDeal := 0.85;
    dmgTaken := 0.75;
    post := L('稳健');
  end
  else if AAction = 'bold' then
  begin
    dmgDeal := 1.15;
    dmgTaken := 1.10;
    post := L('强攻');
  end
  else if AAction = 'desperate' then
  begin
    dmgDeal := 1.45;
    dmgTaken := 1.35;
    post := L('搏命');
  end
  else if AAction = 'flee' then
  begin
    if AllowFlee then
    begin
      SetOutcome(crFlee);
      Exit;
    end;
    Exit;
  end
  else
    Exit;

  AddLog(L('推演开始：你选择【') + post + L('】策略。'), 'start');
  roundCount := 0;
  while (not FFinished) and (Player.Hp > 0) and (Enemy.Hp > 0) and (roundCount < MaxRounds) do
  begin
    Inc(roundCount);
    Round := roundCount;
    if (AAction = 'desperate') and (Player.Hp * 100 div Player.MaxHp < 35) then
      dmgDeal := 1.80;
    // player's strike
    d := CalcDamage(Player.Atk, Enemy.Def, dmgDeal, Player.Crit + IfThen(AAction = 'bold', 8, 0), crit);
    Enemy.Hp := Enemy.Hp - d;
    if Enemy.Hp < 0 then Enemy.Hp := 0;
    if crit then
      AddLog(L('第 ') + IntToStr(roundCount) + L(' 回合：你抓住破绽，暴击造成 ') + IntToStr(d) + L(' 点伤害。'), 'crit')
    else
      AddLog(L('第 ') + IntToStr(roundCount) + L(' 回合：你') + post + L('出手，造成 ') + IntToStr(d) + L(' 点伤害。'), 'hit');
    if Enemy.Hp <= 0 then Break;
    // enemy's strike
    d := CalcDamage(Enemy.Atk, Player.Def, dmgTaken, Enemy.Crit, crit);
    // desperate stance boosts outgoing but lowers defense only when not low hp; keep as configured
    Player.Hp := Player.Hp - d;
    if Player.Hp < 0 then Player.Hp := 0;
    if crit then
      AddLog(L('第 ') + IntToStr(roundCount) + L(' 回合：') + Enemy.Name + L(' 反击暴击，造成 ') + IntToStr(d) + L(' 点伤害。'), 'enemy_crit')
    else
      AddLog(L('第 ') + IntToStr(roundCount) + L(' 回合：') + Enemy.Name + L(' 反击，造成 ') + IntToStr(d) + L(' 点伤害。'), 'enemy_hit');
    eh := Enemy.Hp * 100 div Enemy.MaxHp;
    if (eh < 25) and (Player.Hp > 0) then
      AddLog(L('对手气息已乱，胜利在望。'), 'info');
  end;
  if Enemy.Hp <= 0 then
    SetOutcome(crWin)
  else if Player.Hp <= 0 then
    SetOutcome(crLose)
  else
  begin
    // rounds exhausted: judge by HP percentage
    Round := MaxRounds + 1;
    if Player.HpPercent >= Enemy.HpPercent then
      SetOutcome(crWin)
    else
      SetOutcome(crLose);
  end;
end;

procedure TCombatEngine.ForceTimeoutFinish;
begin
  if (not FActive) or FFinished then Exit;
  AddLog(L('【限时结束】战斗已到强制收场时间，自动退出。'), 'info');
  FleeText := L('时间已到，自动收场');
  SetOutcome(crFlee);
end;

function TCombatEngine.DoAction(const AActionID: string): Boolean;
var
  act: string;
begin
  Result := False;
  if not FActive then Exit;
  act := LowerCase(Trim(AActionID));
  if act = '' then Exit;
  if act = 'close' then
  begin
    if FFinished then
    begin
      FActive := False;
      FLastActionID := act;
      FLastActionKind := 'close';
      ClearActions;
      Result := True;
    end;
    Exit;
  end;
  if FFinished then Exit;

  // validate action exists and is enabled
  if (act <> 'close') then
  begin
    // find in actions
    if not (
      ((Mode = cmDuel) and ((act = 'attack') or (act = 'skill') or (act = 'guard') or (act = 'heal') or ((act = 'flee') and AllowFlee))) or
      ((Mode = cmTactical) and ((act = 'break') or (act = 'block') or (act = 'rush') or (act = 'rest') or ((act = 'flee') and AllowFlee))) or
      ((Mode = cmQuick) and ((act = 'steady') or (act = 'bold') or (act = 'desperate') or ((act = 'flee') and AllowFlee)))
    ) then
      Exit;
    if (Mode = cmDuel) and (act = 'skill') and (Player.Qi < 20) then Exit;
    if (Mode = cmDuel) and (act = 'heal') and ((Player.Qi < 15) or (Player.Hp >= Player.MaxHp)) then Exit;
  end;

  FLastActionID := act;
  case Mode of
    cmDuel: ResolveDuel(act);
    cmTactical: ResolveTactical(act);
    cmQuick: ResolveQuick(act);
  end;
  RefreshStatus;
  RebuildActions;
  FLastActionKind := LastLogKind;
  Result := True;
end;

end.