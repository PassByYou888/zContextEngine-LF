program template_smoke;

{ 模板库回归测试：
  1. 用 gametemplates 单元生成每个战斗 / 小游戏模板工程并调用 ValidateProject 校验；
  2. 用无头 Runner 会话实际进入每个模板，点击子菜单 / 执行战斗动作，验证脚本回调、
     再战 / 重开自跳转和胜负文本；
  3. 若传入 --dir=<目录>，同时把生成的工程落盘，便于用编辑器或 Web 端打开检查。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  SysUtils, Classes, Variants,
  Z.ContextEngine.V2, Z.ContextEditor.Core,
  Z.ContextRunner.Session, Z.ContextRunner.Combat,
  zcontext_editor.gametemplates;

var
  baseDir: string;
  fails: Integer = 0;

procedure Check(ACond: Boolean; const AMsg: string);
begin
  if not ACond then
  begin
    Inc(fails);
    WriteLn('  FAIL: ', AMsg);
  end;
end;

function U8Raw(const s: string): UTF8String;
begin
  SetLength(Result, Length(s));
  if Length(s) > 0 then
    Move(s[1], Result[1], Length(s));
end;

function FeedAllText(S: TContextRunnerSession): UTF8String;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to S.FeedCount - 1 do
    Result := Result + U8Raw(S.FeedPlainText(i)) + UTF8String(#10);
end;

function MenuIndexOfID(S: TContextRunnerSession; const AID: string): Integer;
var
  i: Integer;
begin
  Result := -1;
  for i := 0 to S.MenuItemCount - 1 do
    if S.MenuItemID(i) = AID then
      Exit(i);
end;

function MenuIndexOfTextPart(S: TContextRunnerSession; const APart: string): Integer;
var
  i: Integer;
begin
  Result := -1;
  for i := 0 to S.MenuItemCount - 1 do
    if Pos(APart, S.MenuItemText(i)) > 0 then
      Exit(i);
end;

function ClickMenuID(S: TContextRunnerSession; const AID: string): Boolean;
var
  idx: Integer;
begin
  idx := MenuIndexOfID(S, AID);
  if idx < 0 then
  begin
    WriteLn('  menu id not found: ', AID, ' (menu=', S.MenuID, ' items=', S.MenuItemCount, ')');
    Result := False;
    Exit;
  end;
  Result := S.ClickMenu(idx);
  if not Result then
    WriteLn('  ClickMenu failed: ', S.LastError);
end;

function FindChoicePart(S: TContextRunnerSession; const APart: string): Integer;
var
  i: Integer;
begin
  Result := -1;
  for i := 0 to S.ChoiceCount - 1 do
    if Pos(APart, S.ChoiceText(i)) > 0 then
      Exit(i);
end;

function SaveGeneratedProject(P: TV2Project; const ADir: string): Boolean;
begin
  Result := SaveProjectToDir(P, U8Text(ADir));
end;

function NewBaseProject(const ATitle: string): TV2Project;
begin
  Result := TV2Project.Create;
  Result.Title := U8Text(ATitle);
  Result.Author := U8Text('zContext Studio');
end;

procedure TestBattleTemplate(AIdx: Integer; const ASaveDir: string);
var
  p: TV2Project;
  node: TV2Node;
  info, act, allText, dir: string;
  val: TContextValidation;
  s: TContextRunnerSession;
  guard, ci: Integer;
  outcomeSeen: Boolean;
  mode: string;
begin
  p := NewBaseProject('template-battle');
  try
    node := nil;
    info := '';
    Check(InsertBattleTemplate(p, AIdx, node, info), 'insert battle ' + IntToStr(AIdx) + ': ' + info);
    if node = nil then Exit;
    WriteLn('[Battle ', AIdx, '] ', info);

    val := ValidateProject(p, '');
    try
      Check(val.Ok, 'ValidateProject failed: ' + string(val.Summary));
      if not val.Ok then
        WriteLn('  validation: ', string(val.Summary));
    finally
      val.Free;
    end;

    dir := IncludeTrailingPathDelimiter(ASaveDir) + 'battle_' + IntToStr(AIdx);
    if ASaveDir <> '' then
    begin
      Check(SaveGeneratedProject(p, dir), 'save project ' + dir);
    end
    else
    begin
      dir := IncludeTrailingPathDelimiter(GetTempDir) + 'zctx_tpl_battle_' + IntToStr(AIdx);
      Check(SaveGeneratedProject(p, dir), 'save temp project ' + dir);
    end;

    s := TContextRunnerSession.Create;
    try
      Check(s.LoadProject(dir), 'load project: ' + s.LastError);
      Check(s.Battle <> nil, 'battle not started automatically');
      if s.Battle = nil then Exit;
      mode := s.Battle.ModeKey;
      Check(s.Battle.Active, 'battle not active');
      Check(s.Project.FindBattle(U8Text('tpl_battle_' + BattleTemplateSpecAt(AIdx).Key)) <> nil,
        'battle def not registered');

      guard := 0;
      while (s.Battle <> nil) and s.Battle.Active and (not s.Battle.Finished) and (guard < 80) do
      begin
        Inc(guard);
        if mode = 'duel' then
        begin
          if s.Battle.Player.Qi >= 20 then act := 'skill' else act := 'attack';
        end
        else if mode = 'tactical' then
          act := 'break'
        else
          act := 'bold';
        if not s.BattleAction(act) then
        begin
          WriteLn('  action failed: ', act, ' err=', s.LastError);
          // 某些动作在特定条件下不可用，退回到基础动作
          if mode = 'duel' then
            Check(s.BattleAction('attack'), 'duel fallback attack')
          else if mode = 'tactical' then
            Check(s.BattleAction('rest'), 'tactical fallback rest')
          else
            Check(s.BattleAction('steady'), 'quick fallback steady');
        end;
      end;
      Check((s.Battle = nil) or s.Battle.Finished, 'battle did not finish');
      if (s.Battle <> nil) then
      begin
        Check(s.Battle.Finished, 'battle finished flag false');
        Check(s.BattleAction('close'), 'battle close failed: ' + s.LastError);
      end;
      allText := FeedAllText(s);
      outcomeSeen := (Pos(UTF8String('【战斗胜利】'), allText) > 0) or (Pos(UTF8String('【战斗落败】'), allText) > 0) or
        (Pos(UTF8String('【脱离战斗】'), allText) > 0);
      Check(outcomeSeen, 'battle callback text not found in feed');
      if not outcomeSeen then
        WriteLn('  feed: ', allText);

      // 自跳转“再战一场”应重置并重新开始同一场战斗
      ci := FindChoicePart(s, '再战一场');
      Check(ci >= 0, 'replay choice missing');
      if ci >= 0 then
      begin
        Check(s.ClickChoice(ci), 'replay jump failed: ' + s.LastError);
        Check(s.Battle <> nil, 'replay did not restart battle');
        if s.Battle <> nil then
        begin
          Check(s.Battle.Active, 'replayed battle not active');
          Check((s.Battle.Round <= 1) and (s.Battle.Player.Hp = s.Battle.Player.MaxHp) and (s.Battle.Enemy.Hp = s.Battle.Enemy.MaxHp), 'replayed battle state not reset: round=' + IntToStr(s.Battle.Round) + ' hp=' + IntToStr(s.Battle.Player.Hp) + '/' + IntToStr(s.Battle.Enemy.Hp));
        end;
      end;
    finally
      s.Free;
    end;
  finally
    p.Free;
  end;
end;

procedure TestMiniGameTemplate(AIdx: Integer; const ASaveDir: string);
var
  p: TV2Project;
  node: TV2Node;
  info, dir, allText, mid: string;
  val: TContextValidation;
  s: TContextRunnerSession;
  key: string;
  ci, i: Integer;
  ok: Boolean;
begin
  p := NewBaseProject('template-minigame');
  try
    node := nil;
    info := '';
    Check(InsertMiniGameTemplate(p, AIdx, node, info), 'insert minigame ' + IntToStr(AIdx) + ': ' + info);
    if node = nil then Exit;
    key := MiniGameTemplateSpecAt(AIdx).Key;
    mid := 'menu_mg_' + key;
    WriteLn('[MiniGame ', AIdx, '] ', key, ' — ', info);

    val := ValidateProject(p, '');
    try
      Check(val.Ok, 'ValidateProject failed: ' + string(val.Summary));
      if not val.Ok then
        WriteLn('  validation: ', string(val.Summary));
    finally
      val.Free;
    end;

    dir := IncludeTrailingPathDelimiter(ASaveDir) + 'minigame_' + IntToStr(AIdx) + '_' + key;
    if ASaveDir <> '' then
      Check(SaveGeneratedProject(p, dir), 'save project ' + dir)
    else
    begin
      dir := IncludeTrailingPathDelimiter(GetTempDir) + 'zctx_tpl_mg_' + IntToStr(AIdx);
      Check(SaveGeneratedProject(p, dir), 'save temp project ' + dir);
    end;

    s := TContextRunnerSession.Create;
    try
      Check(s.LoadProject(dir), 'load project: ' + s.LastError);
      Check(s.MenuActive, 'menu not opened automatically');
      Check(s.MenuID = mid, 'menu id mismatch: ' + s.MenuID + ' vs ' + mid);

      // 重开回调
      i := MenuIndexOfID(s, 'restart');
      Check(i >= 0, 'restart item missing');
      if i >= 0 then
      begin
        Check(s.ClickMenu(i), 'restart click failed: ' + s.LastError);
        Check(s.MenuActive, 'menu not reopened after restart');
        Check(s.MenuID = mid, 'menu id changed after restart');
      end;

      // 关闭 + 自跳转重新打开小游戏
      i := MenuIndexOfID(s, 'close');
      Check(i >= 0, 'close item missing');
      if i >= 0 then
      begin
        Check(s.ClickMenu(i), 'close click failed: ' + s.LastError);
        Check(not s.MenuActive, 'menu still active after close');
      end;
      ci := FindChoicePart(s, '重新打开小游戏');
      Check(ci >= 0, 'reopen choice missing');
      if ci >= 0 then
      begin
        Check(s.ClickChoice(ci), 'reopen jump failed: ' + s.LastError);
        Check(s.MenuActive, 'menu not reopened after self jump');
        Check(s.MenuID = mid, 'menu id changed after self jump');
      end;

      // 各小游戏按固定答案 / 合法顺序走一遍
      if key = 'clicknum' then
      begin
        Check(ClickMenuID(s, '7'), 'clicknum 1'); Check(s.MenuActive, 'menu closed after round1');
        Check(ClickMenuID(s, '3'), 'clicknum 2'); Check(s.MenuActive, 'menu closed after round2');
        Check(ClickMenuID(s, '9'), 'clicknum 3'); Check(s.MenuActive, 'menu closed after round3');
        Check(ClickMenuID(s, '1'), 'clicknum 4'); Check(s.MenuActive, 'menu closed after round4');
        Check(ClickMenuID(s, '5'), 'clicknum 5');
        Check(not s.MenuActive, 'menu should close after final round');
        allText := FeedAllText(s);
        Check(Pos(UTF8String('最终得分 5 / 5'), allText) > 0, 'clicknum final score not 5/5');
      end
      else if key = 'guess' then
      begin
        Check(ClickMenuID(s, '1'), 'guess 1'); Check(s.MenuActive, 'guess should continue after 1');
        Check(ClickMenuID(s, '10'), 'guess 10'); Check(s.MenuActive, 'guess should continue after 10');
        Check(ClickMenuID(s, '7'), 'guess 7');
        Check(not s.MenuActive, 'guess should close after correct answer');
        allText := FeedAllText(s);
        Check(Pos(UTF8String('猜中了'), allText) > 0, 'guess win text missing');
      end
      else if key = 'math' then
      begin
        Check(ClickMenuID(s, '7'), 'math 1'); Check(s.MenuActive, 'math round 2 menu');
        Check(ClickMenuID(s, '9'), 'math 2'); Check(s.MenuActive, 'math round 3 menu');
        Check(ClickMenuID(s, '12'), 'math 3'); Check(s.MenuActive, 'math round 4 menu');
        Check(ClickMenuID(s, '14'), 'math 4');
        Check(not s.MenuActive, 'math should close after 4');
        allText := FeedAllText(s);
        Check(Pos(UTF8String('最终得分 4 / 4'), allText) > 0, 'math final score not 4/4');
      end
      else if key = 'riddle' then
      begin
        Check(ClickMenuID(s, 'A'), 'riddle 1'); Check(s.MenuActive, 'riddle 2 menu');
        Check(ClickMenuID(s, 'B'), 'riddle 2'); Check(s.MenuActive, 'riddle 3 menu');
        Check(ClickMenuID(s, 'B'), 'riddle 3');
        Check(not s.MenuActive, 'riddle should close after 3');
        allText := FeedAllText(s);
        Check(Pos(UTF8String('最终得分 3 / 3'), allText) > 0, 'riddle score not 3/3');
      end
      else if key = 'tictactoe' then
      begin
        ok := False;
        for i := 1 to 9 do
        begin
          if not s.MenuActive then
          begin
            ok := True;
            Break;
          end;
          Check(ClickMenuID(s, IntToStr(i)), 'tictactoe click ' + IntToStr(i));
          if not s.MenuActive then
          begin
            ok := True;
            Break;
          end;
        end;
        if not ok then
        begin
          // 点过的格子会提示占用并重开菜单，最多再试一轮 1..9
          for i := 1 to 9 do
          begin
            if not s.MenuActive then
            begin
              ok := True;
              Break;
            end;
            Check(ClickMenuID(s, IntToStr(i)), 'tictactoe retry ' + IntToStr(i));
          end;
        end;
        Check(not s.MenuActive, 'tictactoe should finish');
        allText := FeedAllText(s);
        Check((Pos(UTF8String('你赢了'), allText) > 0) or (Pos(UTF8String('AI 赢了'), allText) > 0) or (Pos(UTF8String('平局'), allText) > 0),
          'tictactoe result text missing');
      end
      else if key = 'whack' then
      begin
        Check(ClickMenuID(s, 'B'), 'whack 1'); Check(s.MenuActive, 'whack 2 menu');
        Check(ClickMenuID(s, 'A'), 'whack 2'); Check(s.MenuActive, 'whack 3 menu');
        Check(ClickMenuID(s, 'C'), 'whack 3'); Check(s.MenuActive, 'whack 4 menu');
        Check(ClickMenuID(s, 'C'), 'whack 4'); Check(s.MenuActive, 'whack 5 menu');
        Check(ClickMenuID(s, 'A'), 'whack 5'); Check(s.MenuActive, 'whack 6 menu');
        Check(ClickMenuID(s, 'B'), 'whack 6');
        Check(not s.MenuActive, 'whack should close after 6');
        allText := FeedAllText(s);
        Check(Pos(UTF8String('最终得分 6 / 6'), allText) > 0, 'whack score not 6/6');
      end
      else if key = 'rps' then
      begin
        Check(ClickMenuID(s, 'paper'), 'rps round1 paper'); Check(s.MenuActive, 'rps round2 menu');
        Check(ClickMenuID(s, 'scissors'), 'rps round2 scissors');
        Check(not s.MenuActive, 'rps should close after 2 wins');
        allText := FeedAllText(s);
        Check(Pos(UTF8String('2 : 0 获胜'), allText) > 0, 'rps win text missing');
      end;
      Check(s.LastError = '', 'LastError not empty: ' + s.LastError);
      Check(s.ExecutedCalls > 0, 'no script calls executed');
    finally
      s.Free;
    end;
  finally
    p.Free;
  end;
end;

procedure TestUniqueIDs;
var
  p: TV2Project;
  n1, n2, n3, n4: TV2Node;
  info: string;
begin
  p := NewBaseProject('unique');
  try
    Check(InsertBattleTemplate(p, 0, n1, info), 'unique battle insert 1');
    Check(InsertBattleTemplate(p, 0, n2, info), 'unique battle insert 2');
    Check((n1 <> nil) and (n2 <> nil) and (n1.Battle <> n2.Battle), 'battle def IDs should be unique');
    Check(InsertMiniGameTemplate(p, 0, n3, info), 'unique mg insert 1');
    Check(InsertMiniGameTemplate(p, 0, n4, info), 'unique mg insert 2');
    Check((n3 <> nil) and (n4 <> nil) and (n3.Menu <> n4.Menu), 'menu IDs should be unique');
    Check(p.Battles.Count = 2, 'expected 2 battle defs, got ' + IntToStr(p.Battles.Count));
    Check(p.Menus.Count = 2, 'expected 2 menus, got ' + IntToStr(p.Menus.Count));
  finally
    p.Free;
  end;
end;

var
  i: Integer;
  arg: string;
  n: Integer;
begin
  baseDir := '';
  for i := 1 to ParamCount do
    if Copy(ParamStr(i), 1, 6) = '--dir=' then
      baseDir := Copy(ParamStr(i), 7, MaxInt);
  if baseDir <> '' then
  begin
    baseDir := ExcludeTrailingPathDelimiter(baseDir);
    if not DirectoryExists(baseDir) then
      ForceDirectories(baseDir);
  end;

  WriteLn('=== template_smoke: generate + validate + run ===');
  n := 0;
  for i := 0 to BattleTemplateCount - 1 do
  begin
    TestBattleTemplate(i, baseDir);
    Inc(n);
  end;
  for i := 0 to MiniGameTemplateCount - 1 do
  begin
    TestMiniGameTemplate(i, baseDir);
    Inc(n);
  end;
  TestUniqueIDs;

  WriteLn('=== RESULT: ', BoolToStr(fails = 0, 'PASS', 'FAIL'),
    ' templates=', n, ' fails=', fails, ' ===');
  if fails <> 0 then
    Halt(3);
end.