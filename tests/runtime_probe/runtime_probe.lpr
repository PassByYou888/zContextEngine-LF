program runtime_probe;

{ Headless regression probe for the legacy-mobile runtime semantics shared by
  the LCL runner, CLI and MCP:
    - scene feed posts on interactive change
    - OpenNumber group/name/value and change notifications
    - clickable highlight callbacks via the script procedure-name argument
    - dynamic highlight cleanup on click
    - task finish system line
    - four-slot save/load with feed reset and scene replay
  Uses byte-length/style checks instead of comparing raw Chinese literals so
  the probe is independent of the host console codepage. }

{$mode delphi}{$H+}
{$CODEPAGE UTF8}

uses
  SysUtils, Variants, Z.ContextRunner.Session;

var
  S: TContextRunnerSession;
  i, fails: Integer;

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

  function CountStyle(Style: TContextFeedStyle): Integer;
  var
    k: Integer;
    it: TContextFeedItem;
  begin
    Result := 0;
    for k := 0 to S.FeedCount - 1 do
    begin
      it := S.FeedItem(k);
      if (it.Kind = cfkText) and (it.Style = Style) then Inc(Result);
    end;
  end;

  function FindHighlight(ADynamic: Boolean; out AIndex: Integer): Boolean;
  var
    k: Integer;
    it: TContextFeedItem;
  begin
    Result := False;
    AIndex := -1;
    for k := 0 to S.FeedCount - 1 do
    begin
      it := S.FeedItem(k);
      if (it.Kind = cfkHighlight) and (it.Dynamic = ADynamic) and it.HasClick then
      begin
        AIndex := k;
        Exit(True);
      end;
    end;
  end;

begin
  fails := 0;
  S := TContextRunnerSession.Create;
  try
    Check(S.LoadProject(ParamStr(1)), 'load project: ' + S.LastError);
    Check(S.FeedCount > 0, 'scene feed posted');
    Check((S.FeedCount > 0) and (S.FeedItem(0).Kind = cfkText) and (S.FeedItem(0).Style = cfsScene),
      'first feed item is scene');
    Check(S.OpenNumberCount = 2, 'two numbers opened');
    Check((S.OpenNumberGroup(0) <> '') and (Length(S.OpenNumberName(0)) = 6) and
      (S.OpenNumberValue(0) = '5'), 'open number 0 group/name/value');
    Check((Length(S.OpenNumberGroup(1)) = 6) and (Length(S.OpenNumberName(1)) = 6) and
      (S.OpenNumberValue(1) = '0'), 'second group parsed');
    Check(S.CurrentTaskText <> '', 'current task header available');
    Check(S.FeedVersion > 0, 'feed version increments');

    Check(S.ClickChoice(0), 'click first choice');
    Check(S.Runtime.Errors.Count = 0, 'no script errors after choice');
    Check(CountStyle(cfsSystem) >= 1, 'task finish system line');
    Check(FindHighlight(False, i), 'static highlight with click posted');
    Check(FindHighlight(True, i), 'dynamic highlight with click posted');
    Check(S.ClickFeed(i), 'click dynamic highlight callback');
    Check(S.OpenNumberValue(1) = '2', 'dynamic callback changed second number');
    // Dynamic highlight lines were cleared on click.
    Check(not FindHighlight(True, i), 'dynamic highlight removed after click');

    S.ClickChoice(0);
    if FindHighlight(False, i) then
    begin
      Check(S.ClickFeed(i), 'click static highlight callback');
      Check(S.OpenNumberValue(0) = '8', 'callback changed first number to 8');
      Check(CountStyle(cfsNumberInfo) >= 1, 'open number change notification');
      Check(S.Runtime.Errors.Count = 0, 'no script errors after highlight click');
    end
    else
      Check(False, 'static highlight re-posted');

    S.SaveRootDir := IncludeTrailingPathDelimiter(GetTempDir) + 'zcontext_runtime_probe_saves';
    Check(S.SaveSlot(1), 'save slot 1: ' + S.LastError);
    Check(S.SlotExists(1) and (S.SlotInfo(1) <> ''), 'slot exists with timestamp');
    Check(not S.SlotExists(2), 'empty slot reported');

    S.ClickChoice(0);
    if FindHighlight(False, i) then
    begin
      S.ClickFeed(i);
      Check(S.OpenNumberValue(0) = '11', 'pre-load mutation');
    end
    else
      Check(False, 'highlight before load');

    Check(S.LoadSlot(1), 'load slot 1: ' + S.LastError);
    Check(S.OpenNumberValue(0) = '8', 'loaded gold restored');
    Check(CountStyle(cfsScene) = 1, 'scene reposted once after load');
    Check((S.FeedCount > 0) and (S.FeedItem(S.FeedCount - 1).Style = cfsSystem),
      'load completion message posted last');
    Check(S.Runtime.Errors.Count = 0, 'no script errors at end');

    if fails = 0 then
      WriteLn('RESULT: PASS')
    else
      WriteLn('RESULT: FAIL fails=', fails);
    if fails <> 0 then Halt(1);
  finally
    S.Free;
  end;
end.