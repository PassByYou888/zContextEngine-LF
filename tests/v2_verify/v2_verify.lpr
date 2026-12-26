program v2_verify;

{ Loads a v2-built .ctxpkg with the runtime core, prints a state summary, and
  optionally compares it structurally against a legacy compiled package.

  usage:
    v2_verify <v2_pkg> [legacy_pkg]
}

{$mode delphi}{$H+}

uses
  SysUtils, Classes, Variants,
  lconvencoding,
  Z.Core, Z.MemoryStream, Z.ListEngine, Z.PascalStrings, Z.UPascalStrings,
  Z.ContextEngine.GameModule,
  Z.ContextEngine.Node,
  Z.ContextEngine.InteractiveNode,
  Z.ContextEngine.Task,
  Z.ContextEngine.NM_LIB,
  Z.ContextEngine.Interface_LIB;

var
  Failures: Integer = 0;

procedure Check(cond: Boolean; const what: UTF8String);
begin
  if cond then
    WriteLn('  [ok] ', what)
  else
  begin
    Inc(Failures);
    WriteLn('  [FAIL] ', what);
  end;
end;

function IsValidUtf8(const b: RawByteString): Boolean;
var
  i, n, need: Integer;
  c: Byte;
begin
  Result := True;
  i := 1;
  n := Length(b);
  while i <= n do
  begin
    c := Ord(b[i]);
    if c < $80 then
    begin
      Inc(i);
      Continue;
    end;
    if (c and $E0) = $C0 then
    begin
      need := 1;
      if c < $C2 then
        Exit(False);
    end
    else if (c and $F0) = $E0 then
      need := 2
    else if (c and $F8) = $F0 then
      need := 3
    else
      Exit(False);
    if i + need > n then
      Exit(False);
    Inc(i);
    while need > 0 do
    begin
      if (Ord(b[i]) and $C0) <> $80 then
        Exit(False);
      Inc(i);
      Dec(need);
    end;
  end;
end;

function BytesOf(const s: SystemString): RawByteString;
begin
  SetLength(Result, Length(s));
  if Length(s) > 0 then
    Move(s[1], Result[1], Length(s));
end;

{ Legacy packages store Interactive/Sub text in GBK; v2 stores UTF-8. }
function NormLegacyText(const s: SystemString; legacy: Boolean): UTF8String;
var
  b: RawByteString;
  ok: Boolean;
  tmp: string;
begin
  b := BytesOf(s);
  if (not legacy) or IsValidUtf8(b) then
  begin
    SetString(Result, PAnsiChar(b), Length(b));
    Exit;
  end;
  SetString(tmp, PAnsiChar(b), Length(b));
  tmp := ConvertEncodingToUTF8(tmp, 'cp936', ok);
  Result := UTF8String(tmp);
end;

function NormNewText(const s: SystemString): UTF8String;
var
  b: RawByteString;
begin
  b := BytesOf(s);
  SetString(Result, PAnsiChar(b), Length(b));
end;

function Fingerprint(eng: TContextInterfaceDataEngine; legacy: Boolean): UTF8String;
var
  sb: TStringList;

  procedure Add(const s: UTF8String);
  begin
    sb.Add(string(s));
  end;

  procedure Walk(n: TContextEngineNodeBase; level: Integer);
  var
    i, j: Integer;
    ind: UTF8String;
    inter: TContextEngineInteractiveNode;
    sub: TContextEngineInteractiveSubNode;
    pb: TContextEngineInteractivePopupBackNode;
    intro: TContextEngineIntroduceNode;
    root: TContextEngineNodeRoot;
    ts: TCore_Strings;
  begin
    ind := StringOfChar(' ', level * 2);
    if n is TContextEngineNodeRoot then
    begin
      root := TContextEngineNodeRoot(n);
      Add(ind + 'Root id=' + UTF8String(IntToStr(root.ID)) + ' entry=' + NormLegacyText(root.EntryInteractiveNode, legacy));
    end
    else if n is TContextEngineInteractiveNode then
    begin
      inter := TContextEngineInteractiveNode(n);
      Add(ind + 'Interactive id=' + UTF8String(IntToStr(inter.ID)) + ' visibledTitle=' + UTF8String(BoolToStr(inter.VisibledTitleText, True)) +
        ' printTrigger=' + UTF8String(BoolToStr(inter.PrintTriggerInfo, True)) +
        ' activeIdx=' + UTF8String(IntToStr(inter.ActiveOriginTextIndex)) +
        ' table=' + UTF8String(IntToStr(inter.OriginTextTable.Count)));
      ts := inter.OriginText;
      for j := 0 to ts.Count - 1 do
        Add(ind + '  T:' + NormLegacyText(ts[j], legacy));
      for i := 0 to inter.OriginTextTable.Count - 1 do
      begin
        ts := TCore_Strings(inter.OriginTextTable[i]);
        for j := 0 to ts.Count - 1 do
          Add(ind + '  TT' + UTF8String(IntToStr(i)) + ':' + NormLegacyText(ts[j], legacy));
      end;
    end
    else if n is TContextEngineInteractiveSubNode then
    begin
      sub := TContextEngineInteractiveSubNode(n);
      Add(ind + 'Sub id=' + UTF8String(IntToStr(sub.ID)) + ' usesPopup=' + UTF8String(BoolToStr(sub.UsesPopupJump, True)) +
        ' visible=' + UTF8String(BoolToStr(sub.Visible, True)) +
        ' usedPlan=' + UTF8String(BoolToStr(sub.UsedPlanJump, True)) +
        ' activePlan=' + UTF8String(IntToStr(sub.ActivePlanIndex)) +
        ' noVisShow=' + UTF8String(BoolToStr(sub.NoVisibleTimeCanShowEffect, True)) +
        ' linkTask=' + UTF8String(IntToStr(sub.LinkTaskProgress)));
      Add(ind + '  jump=' + NormLegacyText(sub.JumpInteractiveNode, legacy));
      Add(ind + '  detail=' + NormLegacyText(sub.detail, legacy));
      ts := sub.PlanJumpTable;
      for j := 0 to ts.Count - 1 do
        Add(ind + '  PJ:' + NormLegacyText(ts[j], legacy));
    end
    else if n is TContextEngineInteractivePopupBackNode then
    begin
      pb := TContextEngineInteractivePopupBackNode(n);
      Add(ind + 'PopupBack id=' + UTF8String(IntToStr(pb.ID)) + ' visible=' + UTF8String(BoolToStr(pb.Visible, True)));
    end
    else if n is TContextEngineIntroduceNode then
    begin
      intro := TContextEngineIntroduceNode(n);
      Add(ind + 'Introduce id=' + UTF8String(IntToStr(intro.ID)) + ' path=' + NormLegacyText(intro.IntroduceNodePath, legacy));
    end
    else
      Add(ind + n.ClassName + ' id=' + UTF8String(IntToStr(n.ID)) + ' text=' + NormLegacyText(n.Text, legacy));
    for i := 0 to n.Count - 1 do
      Walk(n[i], level + 1);
  end;

begin
  sb := TStringList.Create;
  try
    Add('TITLE:' + NormLegacyText(eng.Title, False));
    Add('AUTHOR:' + NormLegacyText(eng.Author, False));
    Add('WEB:' + NormLegacyText(eng.Web, False));
    Add('WELCOME:' + UTF8String(IntToStr(eng.WelcomeInfo.Count)));
    Walk(eng.RootNode, 0);
    Result := UTF8String(sb.Text);
  finally
    sb.Free;
  end;
end;

function ToSys(const s: UTF8String): SystemString;
begin
  SetLength(Result, Length(s));
  if Length(s) > 0 then
    Move(s[1], Result[1], Length(s));
end;

procedure SortStrList(L: TStringList);
var
  i, j: Integer;
  t: string;
begin
  for i := 1 to L.Count - 1 do
  begin
    t := L[i];
    j := i - 1;
    while (j >= 0) and (CompareStr(L[j], t) > 0) do
    begin
      L[j + 1] := L[j];
      Dec(j);
    end;
    L[j + 1] := t;
  end;
end;

function NumberFingerprint(eng: TContextInterfaceDataEngine; legacy: Boolean): UTF8String;
var
  names: TCore_StringList;
  sorted: TStringList;
  i: Integer;
  nm: TNumberModule;
  sb: TStringList;
  cur: UTF8String;
begin
  sb := TStringList.Create;
  names := TCore_StringList.Create;
  sorted := TStringList.Create;
  try
    eng.Number.List.GetNameList(names);
    for i := 0 to names.Count - 1 do
      sorted.Add(string(NormLegacyText(names[i], legacy)));
    SortStrList(sorted);
    for i := 0 to sorted.Count - 1 do
    begin
      nm := eng.Number[ToSys(UTF8String(sorted[i]))];
      sb.Add('NM ' + sorted[i]);
      sb.Add('  symbol=' + string(NormLegacyText(nm.SymbolName, legacy)));
      sb.Add('  desc=' + string(NormLegacyText(nm.Description, legacy)));
      sb.Add('  detail=' + string(NormLegacyText(nm.DetailDescription, legacy)));
      cur := UTF8String(VarToStr(nm.OriginValue));
      sb.Add('  origin=' + string(cur));
      cur := UTF8String(VarToStr(nm.CurrentValue));
      sb.Add('  current=' + string(cur));
    end;
    Result := UTF8String(sb.Text);
  finally
    sorted.Free;
    names.Free;
    sb.Free;
  end;
end;

function TaskFingerprint(eng: TContextInterfaceDataEngine; legacy: Boolean): UTF8String;
var
  sb: TStringList;

  procedure Add(const s: UTF8String);
  begin
    sb.Add(string(s));
  end;

  procedure WalkTask(t: TTaskBase; level: Integer);
  var
    ind: UTF8String;
    i: Integer;
    ts: TCore_Strings;
    vnames: TCore_StringList;
    vsorted: TStringList;
    clk: TTaskForTimeClock;
  begin
    ind := StringOfChar(' ', level * 2);
    Add(ind + 'TASK ' + UTF8String(GetTaskEngineClassRegistedName(t.ClassType)) +
      ' id=' + UTF8String(IntToStr(t.ID)) +
      ' vis=' + UTF8String(BoolToStr(t.Visible, True)) +
      ' ext=' + UTF8String(BoolToStr(t.Extracted, True)) +
      ' sil=' + UTF8String(BoolToStr(t.Silence, True)) +
      ' states=' + UTF8String(IntToStr(Ord(tsOpened in t.States))) + UTF8String(IntToStr(Ord(tsFinished in t.States))));
    Add(ind + '  name=' + NormLegacyText(t.Name, legacy));
    Add(ind + '  flag=' + NormLegacyText(t.flag, legacy));
    Add(ind + '  text=' + NormLegacyText(t.Text, legacy));
    Add(ind + '  stateInfo=' + NormLegacyText(t.StateInformation, legacy));
    ts := t.Description;
    for i := 0 to ts.Count - 1 do
      Add(ind + '  D:' + NormLegacyText(ts[i], legacy));
    ts := t.Log;
    for i := 0 to ts.Count - 1 do
      Add(ind + '  L:' + NormLegacyText(ts[i], legacy));
    vnames := TCore_StringList.Create;
    vsorted := TStringList.Create;
    try
      t.UserVariants.GetNameList(vnames);
      for i := 0 to vnames.Count - 1 do
        vsorted.Add(string(NormLegacyText(vnames[i], legacy)));
      SortStrList(vsorted);
      for i := 0 to vsorted.Count - 1 do
      begin
        Add(ind + '  V:' + UTF8String(vsorted[i]) + '=' +
          UTF8String(VarToStr(t.UserVariants[ToSys(UTF8String(vsorted[i]))])));
      end;
    finally
      vsorted.Free;
      vnames.Free;
    end;
    if t is TTaskForTimeClock then
    begin
      clk := TTaskForTimeClock(t);
      Add(ind + '  CLK enabled=' + UTF8String(BoolToStr(clk.EnabledTimer, True)) +
        ' cycle=' + UTF8String(FloatToStr(clk.TriggerCycle)));
    end;
    for i := 0 to t.Count - 1 do
      WalkTask(t[i], level + 1);
  end;

begin
  sb := TStringList.Create;
  try
    WalkTask(eng.Task, 0);
    Result := UTF8String(sb.Text);
  finally
    sb.Free;
  end;
end;

function StreamBytes(s: TCore_Stream): RawByteString;
begin
  Result := '';
  if s = nil then
    Exit;
  s.Position := 0;
  SetLength(Result, s.Size);
  if s.Size > 0 then
    s.ReadBuffer(Result[1], s.Size);
end;

procedure PrintState(const tag: UTF8String; eng: TContextInterfaceDataEngine);
var
  i: Integer;
  sub: TContextEngineInteractiveSubNode;
begin
  WriteLn(RawByteString('--- ' + tag + ' ---'));
  if eng.Interactive <> nil then
    WriteLn('  interactive=', UTF8String(eng.Interactive.Path),
      ' originLines=', eng.Interactive.OriginText.Count,
      ' subs=', eng.InteractiveSubList.Count)
  else
    WriteLn('  interactive=nil');
  WriteLn('  interactiveTextLen=', Length(eng.InteractiveText),
    ' macroAsciiQuestionMarks=', Length(eng.InteractiveText) - Length(StringReplace(string(eng.InteractiveText), '?', '', [rfReplaceAll])));
  for i := 0 to eng.InteractiveSubList.Count - 1 do
  begin
    sub := TContextEngineInteractiveSubNode(eng.InteractiveSubList[i]);
    if i < 8 then
      WriteLn('  sub[', i, '] visible=', sub.Visible, ' detail=', UTF8String(sub.detail));
  end;
end;

function LoadEng(const fn: AnsiString; out ms: TMS64): TContextInterfaceDataEngine;
begin
  ms := TMS64.Create;
  ms.LoadFromFile(fn);
  ms.Position := 0;
  Result := TContextInterfaceDataEngine.Create(ms);
  Result.Install;
  Result.Loaded;
  Result.Update;
end;

var
  msNew, msOld: TMS64;
  engNew, engOld: TContextInterfaceDataEngine;
  fnNew, fnOld: AnsiString;
  fpNew, fpOld: UTF8String;
  i: Integer;
  subNew, subOld: TContextEngineInteractiveSubNode;
  slNew, slOld: TStringList;
  k, maxk: Integer;
  fnRes: UTF8String;
  bN, bO: RawByteString;

begin
  if ParamCount < 1 then
  begin
    WriteLn('usage: v2_verify <v2_pkg> [legacy_pkg]');
    Halt(1);
  end;
  fnNew := ParamStr(1);
  engNew := LoadEng(fnNew, msNew);
  try
    WriteLn('=== v2 package: ', fnNew, ' size=', msNew.Size);
    WriteLn('  title=', NormLegacyText(engNew.Title, False), ' author=', NormLegacyText(engNew.Author, False),
      ' web=', NormLegacyText(engNew.Web, False), ' welcome=', engNew.WelcomeInfo.Count);
    WriteLn('  rootChildren=', engNew.RootNode.Count, ' nodeTotal=', GetNodeTotal(engNew.RootNode));
    Check(engNew.RootNode.Count > 0, 'root has children');
    Check(engNew.Interactive <> nil, 'entry interactive resolved');
    Check((engNew.Interactive <> nil) and (engNew.Interactive.OriginText.Count > 0), 'interactive has text');
    Check(engNew.InteractiveText <> '', 'interactiveText non-empty');
    // UTF-8 Macro check: Chinese text must survive Macro() (no '?')
    if (engNew.Interactive <> nil) and (engNew.Interactive.OriginText.Count > 0) then
    begin
      Check(Pos(string(UTF8String('?')), string(engNew.InteractiveText)) = 0, 'macro text keeps CJK (no ?)');
    end;
    PrintState('v2 after Loaded', engNew);

    if ParamCount >= 2 then
    begin
      fnOld := ParamStr(2);
      engOld := LoadEng(fnOld, msOld);
      try
        WriteLn('=== legacy package: ', fnOld, ' size=', msOld.Size);
        fpNew := Fingerprint(engNew, False);
        fpOld := Fingerprint(engOld, True);
        WriteLn('  fingerprint bytes: new=', Length(fpNew), ' old=', Length(fpOld));
        Check(fpNew = fpOld, 'full node tree fingerprint matches legacy package');
        WriteLn('  numbers: new=', engNew.Number.List.Count, ' old=', engOld.Number.List.Count);
        Check(engNew.Number.List.Count = engOld.Number.List.Count, 'number count matches');
        Check(NumberFingerprint(engNew, False) = NumberFingerprint(engOld, True),
          'number modules fingerprint matches legacy package');
        WriteLn('  tasks: new=', GetTaskTotal(engNew.Task), ' old=', GetTaskTotal(engOld.Task));
        Check(GetTaskTotal(engNew.Task) = GetTaskTotal(engOld.Task), 'task count matches');
        Check(TaskFingerprint(engNew, False) = TaskFingerprint(engOld, True),
          'task tree fingerprint matches legacy package');
        if (ParamCount >= 3) and (ParamStr(3) <> '') then
        begin
          fnRes := UTF8String(ParamStr(3));
          Check(engNew.ExistsResourceStream(ToSys(fnRes)), 'v2 resource exists: ' + fnRes);
          Check(engOld.ExistsResourceStream(ToSys(fnRes)), 'legacy resource exists: ' + fnRes);
          if engNew.ExistsResourceStream(ToSys(fnRes)) and engOld.ExistsResourceStream(ToSys(fnRes)) then
          begin
            bN := StreamBytes(engNew.GetResourceStream(ToSys(fnRes)));
            bO := StreamBytes(engOld.GetResourceStream(ToSys(fnRes)));
            Check((Length(bN) > 0) and (bN = bO), 'resource bytes match legacy package (' + fnRes + ')');
          end;
        end;
        if fpNew <> fpOld then
        begin
          slNew := TStringList.Create;
          slOld := TStringList.Create;
          try
            slNew.Text := string(fpNew);
            slOld.Text := string(fpOld);
            slNew.SaveToFile(ExtractFilePath(ParamStr(0)) + 'fp_new.txt');
            slOld.SaveToFile(ExtractFilePath(ParamStr(0)) + 'fp_old.txt');
            maxk := slNew.Count;
            if slOld.Count > maxk then
              maxk := slOld.Count;
            for k := 0 to maxk - 1 do
            begin
              if (k >= slNew.Count) or (k >= slOld.Count) or (slNew[k] <> slOld[k]) then
              begin
                WriteLn('  first diff at line ', k);
                if k < slNew.Count then
                  WriteLn('    NEW: ', UTF8String(slNew[k]))
                else
                  WriteLn('    NEW: <eof>');
                if k < slOld.Count then
                  WriteLn('    OLD: ', UTF8String(slOld[k]))
                else
                  WriteLn('    OLD: <eof>');
                Break;
              end;
            end;
          finally
            slNew.Free;
            slOld.Free;
          end;
        end;

        // click the same first visible option in both and compare resulting state
        subNew := nil;
        for i := 0 to engNew.InteractiveSubList.Count - 1 do
        begin
          subNew := TContextEngineInteractiveSubNode(engNew.InteractiveSubList[i]);
          if subNew.Visible and (Trim(subNew.detail) <> '') then
            Break;
          subNew := nil;
        end;
        subOld := nil;
        for i := 0 to engOld.InteractiveSubList.Count - 1 do
        begin
          subOld := TContextEngineInteractiveSubNode(engOld.InteractiveSubList[i]);
          if subOld.Visible and (Trim(subOld.detail) <> '') then
            Break;
          subOld := nil;
        end;
        if (subNew <> nil) and (subOld <> nil) then
        begin
          WriteLn('  clicking first visible option in both...');
          engNew.Click(subNew);
          engOld.Click(subOld);
          engNew.Update;
          engOld.Update;
          Check(engNew.Interactive.Path = engOld.Interactive.Path, 'post-click interactive path matches');
          Check(NormLegacyText(engNew.InteractiveText, False) <> '', 'post-click text non-empty');
          fpNew := Fingerprint(engNew, False);
          fpOld := Fingerprint(engOld, True);
          // node state stays equal structurally (fingerprint is static tree)
          Check(fpNew = fpOld, 'fingerprint still matches after click');
        end
        else
          WriteLn('  no visible option with detail to click (skipped click compare)');
      finally
        engOld.Free;
        msOld.Free;
      end;
    end;
  finally
    engNew.Free;
    msNew.Free;
  end;
  if Failures = 0 then
    WriteLn('RESULT: PASS')
  else
  begin
    WriteLn('RESULT: FAIL failures=', Failures);
    Halt(2);
  end;
end.