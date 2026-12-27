program darkroom_probe;

{ Headless full-playthrough probe for the shipped 《小黑屋》 project.
  Drives the same TContextRunnerSession used by the GUI/CLI/MCP, plays the
  whole game by clicking real visible choices and clickable highlight lines,
  waits through fire decay/production ticks, exercises every callback, then
  checks save/load on the victory state. }

{$mode delphi}{$H+}
{$CODEPAGE UTF8}

uses
  SysUtils, Variants, Z.ContextRunner.Session;

var
  S: TContextRunnerSession;
  fails, i, iter, hl: Integer;

  procedure Check(Cond: Boolean; const Name: string);
  begin
    if Cond then
      WriteLn('ok   ', Name)
    else
    begin
      WriteLn('FAIL ', Name);
      Inc(fails);
    end;
  end;

  function HasChoice(const Sub: string): Boolean;
  var
    n: Integer;
  begin
    Result := False;
    for n := 0 to S.ChoiceCount - 1 do
      if Pos(Sub, S.ChoiceText(n)) > 0 then
        Exit(True);
  end;

  function ClickSub(const Sub: string): Boolean;
  var
    n: Integer;
  begin
    Result := False;
    for n := 0 to S.ChoiceCount - 1 do
      if Pos(Sub, S.ChoiceText(n)) > 0 then
      begin
        Result := S.ClickChoice(n);
        Exit;
      end;
  end;

  function FindHighlight(out AIndex: Integer): Boolean;
  var
    n: Integer;
    it: TContextFeedItem;
  begin
    Result := False;
    AIndex := -1;
    for n := S.FeedCount - 1 downto 0 do
    begin
      it := S.FeedItem(n);
      if (it.Kind = cfkHighlight) and it.HasClick then
      begin
        AIndex := n;
        Exit(True);
      end;
    end;
  end;

  function FeedHas(const Sub: string): Boolean;
  var
    n: Integer;
  begin
    Result := False;
    for n := 0 to S.FeedCount - 1 do
      if (Pos(Sub, S.FeedTitle(n)) > 0) or (Pos(Sub, S.FeedBody(n)) > 0) then
        Exit(True);
  end;

  function Num(n: Integer): Integer;
  begin
    if n < S.OpenNumberCount then
      Result := StrToIntDef(S.OpenNumberValue(n), 0)
    else
      Result := 0;
  end;

var
  victory, saved: Boolean;
  sawMap, sawChest, sawLocker, sawGlow, sawTower, sawEcho, sawHome, sawTrade, sawScrap: Boolean;
  sawHut, sawTrap, sawFarm, sawSaw: Boolean;

  procedure ScanFlags;
  begin
    if FeedHas('三条路') then sawMap := True;
    if FeedHas('箱盖弹开') then sawChest := True;
    if FeedHas('铁锁应声而落') then sawLocker := True;
    if FeedHas('矿洞深处的风忽然停了') then sawGlow := True;
    if FeedHas('石砌的烽火台') then sawTower := True;
    if FeedHas('那簇火光闪了三下') then sawEcho := True;
    if FeedHas('灯火很小') then sawHome := True;
    if FeedHas('旅人喝下热汤') then sawTrade := True;
    if FeedHas('你捡起铁片') then sawScrap := True;
    if FeedHas('猎棚搭好了') then sawHut := True;
    if FeedHas('捕兽夹埋在') then sawTrap := True;
    if FeedHas('开出一小块田') then sawFarm := True;
    if FeedHas('柴棚搭好了') then sawSaw := True;
  end;

begin
  fails := 0;
  victory := False;
  saved := False;
  sawMap := False; sawChest := False; sawLocker := False; sawGlow := False;
  sawTower := False; sawEcho := False; sawHome := False; sawTrade := False; sawScrap := False;
  sawHut := False; sawTrap := False; sawFarm := False; sawSaw := False;

  S := TContextRunnerSession.Create;
  try
    Check(S.LoadPath(ParamStr(1)), 'load project: ' + S.LastError);
    Check(Length(S.Title) > 0, 'title present (len=' + IntToStr(Length(S.Title)) + ')');
    Check(HasChoice('生火') and (S.ChoiceCount = 1), 'initial only 生火');
    Check(S.OpenNumberCount = 7, 'seven status numbers opened');
    Check(S.TaskCount = 7, 'seven tasks registered');
    Check(S.ShowAllDisplayTasks >= 1, 'show all tasks returns entries');
    Check(S.Runtime.Errors.Count = 0, 'no script errors after load');

    // Opening-number detail click should append an info card, never error.
    i := S.FeedCount;
    Check(S.ClickOpenNumber(0), 'click open number detail');
    Check(S.FeedCount > i, 'detail card appended');
    Check(S.Runtime.Errors.Count = 0, 'no script errors after open number click');

    // Light fire, let it decay to zero, relight: exercises Progress/extinguish.
    Check(ClickSub('生火'), 'click 生火');
    Check(Num(0) > 0, 'fire lit');
    for i := 1 to 120 do
      S.Progress(1.0);
    Check(Num(0) = 0, 'fire decayed to zero after waiting');
    Check(FeedHas('火灭了'), 'fire-out notification posted');
    Check(HasChoice('重新生火'), '重新生火 appears when fire is out');
    Check(S.Runtime.Errors.Count = 0, 'no script errors while idle');
    Check(ClickSub('重新生火'), 'click 重新生火');
    Check(Num(0) > 0, 'fire relit');
    ScanFlags;

    // Main auto-play loop.
    for iter := 1 to 2000 do
    begin
      S.Progress(1.0);

      if FindHighlight(hl) then
      begin
        S.ClickFeed(hl);
        ScanFlags;
        if S.Runtime.Errors.Count > 0 then
          Break;
        Continue;
      end;

      if HasChoice('回望火堆') then
      begin
        victory := True;
        Break;
      end;

      if HasChoice('生火') or HasChoice('重新生火') then
      begin
        ClickSub('生火');
        if not HasChoice('添柴') then
          ClickSub('重新生火');
        Continue;
      end;

      if HasChoice('收留门外的陌生人') then
      begin
        ClickSub('收留门外的陌生人');
        ScanFlags;
        Continue;
      end;

      if HasChoice('修木屋') then
      begin
        ClickSub('修木屋');
        ScanFlags;
        Continue;
      end;

      // Base camp.
      if HasChoice('添柴') or HasChoice('拾柴') then
      begin
        if HasChoice('接待门外的访客') then
        begin
          ClickSub('接待门外的访客');
          ScanFlags;
          Continue;
        end;

        // Wait at camp until the traveler event arrives and trade callback is exercised.
        if (not sawTrade) and HasChoice('去尘路探索') then
        begin
          if (Num(0) < 15) and (Num(1) >= 1) and HasChoice('添柴') then
            ClickSub('添柴')
          else if (Num(1) = 0) and HasChoice('拾柴') then
            ClickSub('拾柴');
          Continue;
        end;

        // Keep the fire alive first.
        if (Num(0) < 18) and (Num(1) >= 1) and HasChoice('添柴') then
        begin
          ClickSub('添柴');
          Continue;
        end;

        // Build each facility once when affordable, keeping a little buffer.
        if Num(0) >= 12 then
        begin
          if HasChoice('修猎棚') then begin ClickSub('修猎棚'); ScanFlags; Continue; end;
          if HasChoice('修捕兽夹') then begin ClickSub('修捕兽夹'); ScanFlags; Continue; end;
          if HasChoice('开垦农田') then begin ClickSub('开垦农田'); ScanFlags; Continue; end;
          if HasChoice('修柴棚') then begin ClickSub('修柴棚'); ScanFlags; Continue; end;
        end;

        // Stock torches before leaving.
        if (Num(5) < 2) and HasChoice('制作火把') then
        begin
          ClickSub('制作火把');
          Continue;
        end;

        // Only leave once wood/torch/fire are healthy enough for the road.
        if HasChoice('去尘路探索') and (Num(1) >= 14) and (Num(5) >= 1) and (Num(0) >= 22) then
        begin
          ClickSub('去尘路探索');
          ScanFlags;
          Continue;
        end;

        if HasChoice('拾柴') then
        begin
          ClickSub('拾柴');
          ScanFlags;
          Continue;
        end;

        if HasChoice('添柴') then
        begin
          ClickSub('添柴');
          Continue;
        end;
      end;

      // Dust road.
      if HasChoice('继续往深处走') then
      begin
        if HasChoice('搜寻附近的废墟') then
        begin
          ClickSub('搜寻附近的废墟');
          ScanFlags;
          Continue;
        end;

        // Keep walking until the random iron chest highlight has been exercised.
        if (not sawChest) and HasChoice('继续往深处走') then
        begin
          ClickSub('继续往深处走');
          ScanFlags;
          Continue;
        end;

        if sawGlow then
        begin
          if HasChoice('循着旧地图走向雾林') then
          begin
            ClickSub('循着旧地图走向雾林');
            ScanFlags;
            Continue;
          end;
          // Need another exploration count or food: go home and set out again.
          if HasChoice('返回小屋') then
          begin
            ClickSub('返回小屋');
            Continue;
          end;
        end
        else if HasChoice('进入废弃矿洞') then
        begin
          ClickSub('进入废弃矿洞');
          ScanFlags;
          Continue;
        end;

        if HasChoice('循着旧地图走向雾林') then
        begin
          ClickSub('循着旧地图走向雾林');
          ScanFlags;
          Continue;
        end;

        if HasChoice('返回小屋') and ((Num(5) = 0) or (Num(1) < 15)) then
        begin
          ClickSub('返回小屋');
          Continue;
        end;

        if HasChoice('继续往深处走') then
        begin
          ClickSub('继续往深处走');
          ScanFlags;
          Continue;
        end;

        if HasChoice('返回小屋') then
        begin
          ClickSub('返回小屋');
          Continue;
        end;
      end;

      // Mine.
      if HasChoice('深入矿洞') then
      begin
        if not sawGlow then
        begin
          ClickSub('深入矿洞');
          ScanFlags;
          Continue;
        end
        else if HasChoice('离开矿洞') then
        begin
          ClickSub('离开矿洞');
          ScanFlags;
          Continue;
        end;
      end;

      // Fog forest / tower.
      if HasChoice('在雾里继续摸索') or HasChoice('登上烽火台') or HasChoice('点燃信号烽火') then
      begin
        if HasChoice('点燃信号烽火') then
        begin
          ClickSub('点燃信号烽火');
          ScanFlags;
          Continue;
        end;
        if HasChoice('登上烽火台') then
        begin
          ClickSub('登上烽火台');
          ScanFlags;
          Continue;
        end;
        if HasChoice('在雾里继续摸索') then
        begin
          ClickSub('在雾里继续摸索');
          ScanFlags;
          Continue;
        end;
        if HasChoice('返回尘路') then
        begin
          ClickSub('返回尘路');
          ScanFlags;
          Continue;
        end;
      end;

      // Fallback: leave mode if only a return button is around.
      if HasChoice('返回尘路') then
      begin
        ClickSub('返回尘路');
        ScanFlags;
        Continue;
      end;
      if HasChoice('返回小屋') then
      begin
        ClickSub('返回小屋');
        ScanFlags;
        Continue;
      end;
      if HasChoice('离开矿洞') then
      begin
        ClickSub('离开矿洞');
        ScanFlags;
        Continue;
      end;
      if S.ChoiceCount > 0 then
      begin
        S.ClickChoice(0);
        ScanFlags;
        Continue;
      end;

      // No choices at all: keep progressing (should not happen unless victory).
      if (iter mod 200) = 0 then
        WriteLn('... waiting iter=', iter);
    end;

    ScanFlags;
    Check(victory, 'reached victory (回望火堆 available)');
    Check(S.Runtime.Errors.Count = 0, 'no script errors during playthrough');
    Check(Num(0) > 0, 'fire still burning at victory');
    Check(sawMap, 'callback: read map');
    Check(sawChest, 'callback: open chest');
    Check(sawLocker, 'callback: smash locker');
    Check(sawGlow, 'callback: dig glow ore');
    Check(sawTower, 'callback: find tower');
    Check(sawEcho, 'callback: signal echo');
    Check(sawScrap, 'callback: pick up scrap');
    Check(sawHut and sawTrap and sawFarm and sawSaw, 'all four facilities built');
    Check(sawTrade, 'callback: traveler trade callback');

    if victory then
    begin
      // Victory interaction + home callback.
      if FindHighlight(hl) then
        S.ClickFeed(hl);
      ScanFlags;
      Check(ClickSub('回望火堆'), 'click 回望火堆');
      if FindHighlight(hl) then
        S.ClickFeed(hl);
      ScanFlags;
      Check(sawHome, 'callback: look home');
      Check(ClickSub('守在火边'), 'click 守在火边');
      Check(S.Runtime.Errors.Count = 0, 'no script errors after victory interactions');

      // Four-slot save/load on the dynamic game state.
      S.SaveRootDir := IncludeTrailingPathDelimiter(GetTempDir) + 'zcontext_darkroom_probe_saves';
      saved := S.SaveSlot(1);
      Check(saved, 'save slot 1: ' + S.LastError);
      Check(S.SlotExists(1) and (S.SlotInfo(1) <> ''), 'slot info present');
      Check(ClickSub('回望火堆'), 'mutate state before load');
      Check(S.LoadSlot(1), 'load slot 1: ' + S.LastError);
      Check(HasChoice('回望火堆'), 'loaded state is still victory');
      Check(S.Runtime.Errors.Count = 0, 'no script errors after load');
    end;

    if fails = 0 then
      WriteLn('RESULT: PASS iter=', iter)
    else
      WriteLn('RESULT: FAIL fails=', fails, ' iter=', iter);
    if fails <> 0 then Halt(1);
  finally
    S.Free;
  end;
end.







