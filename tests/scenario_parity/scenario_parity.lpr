program scenario_parity;

{ v2 FPC scenario runtime parity driver: loads the migrated combined scenario
  project through TContextRunnerSession and replays the identical deterministic
  policy as scenario_old.dpr (choice cycle + periodic NM_score click + ticks). }

{$mode delphi}{$H+}
{$CODEPAGE UTF8}

uses
  SysUtils, Classes, Variants,
  Z.Core, Z.ListEngine, Z.PascalStrings,
  Z.ContextEngine.NM_LIB, Z.ContextEngine.Interface_LIB,
  Z.ContextEngine.Task, Z.ContextEngine.Node,
  Z.ContextRunner.Session, Z.ContextEngine.ScriptHost;

type
  TNumEntry = record
    Key: UTF8String;
    Line: UTF8String;
  end;
  TU8Array = array of UTF8String;

var
  OutStream: TFileStream;
  ProjectPath, TraceFile: string;
  MaxSteps, ChoiceCursor, StepNo, TickCount: Integer;
  Session: TContextRunnerSession;
  NumList: TCore_ListForObj;
  ChoiceUseCount: TStringList;

function LabelClickCount(const lab: string): Integer;
var
  p: Integer;
begin
  p := ChoiceUseCount.IndexOfName(lab);
  if p >= 0 then
    Result := StrToIntDef(ChoiceUseCount.ValueFromIndex[p], 0)
  else
    Result := 0;
end;

procedure BumpLabelClickCount(const lab: string);
var
  p: Integer;
begin
  p := ChoiceUseCount.IndexOfName(lab);
  if p >= 0 then
    ChoiceUseCount.ValueFromIndex[p] := IntToStr(StrToIntDef(ChoiceUseCount.ValueFromIndex[p], 0) + 1)
  else
    ChoiceUseCount.Add(lab + '=' + '1');
end;

function PickChoiceIndex(Count: Integer): Integer;
var
  i, c, bestCount: Integer;
  lab: string;
begin
  Result := 0;
  if Count <= 0 then Exit;
  bestCount := MaxInt;
  for i := 0 to Count - 1 do
  begin
    lab := Session.ChoiceText(i);
    c := LabelClickCount(lab);
    if c < bestCount then
    begin
      bestCount := c;
      Result := i;
    end;
  end;
end;

function ToU8(const s: string): UTF8String;
begin
  SetLength(Result, Length(s));
  if Length(s) > 0 then Move(s[1], Result[1], Length(s));
end;

function SysU8(const s: SystemString): UTF8String;
begin
  SetLength(Result, Length(s));
  if Length(s) > 0 then Move(s[1], Result[1], Length(s));
end;

procedure WriteRaw(const s: UTF8String);
begin
  if Length(s) > 0 then OutStream.WriteBuffer(s[1], Length(s));
end;

function J(const s: UTF8String): UTF8String;
var
  i: Integer;
  c: Char;
  b: Byte;
begin
  Result := '"';
  for i := 1 to Length(s) do
  begin
    c := s[i];
    case c of
      '"': Result := Result + '\"';
      '\': Result := Result + '\\';
      #8: Result := Result + '\b';
      #9: Result := Result + '\t';
      #10: Result := Result + '\n';
      #12: Result := Result + '\f';
      #13: Result := Result + '\r';
    else
      b := Ord(c);
      if b < 32 then
        Result := Result + '\u' + UTF8String(IntToHex(b, 4))
      else
        Result := Result + s[i];
    end;
  end;
  Result := Result + '"';
end;

procedure AppendLogLine(const s: UTF8String);
begin
  WriteRaw(s + #10);
end;

function NumValueText(n: TNumberModule): UTF8String;
begin
  try
    Result := SysU8(NMVarToStr(n.CurrentValue));
  except
    Result := '?';
  end;
end;

function NumNameText(n: TNumberModule): UTF8String;
begin
  Result := SysU8(n.Name);
  if Result = '' then Result := SysU8(n.SymbolName);
end;

procedure CollectVisibleTasks(t: TTaskBase; var tasks: TU8Array);
var
  i: Integer;
  st: UTF8String;
begin
  if t = nil then Exit;
  if t.Visible then
  begin
    if t.IsFinished then st := 'finished'
    else if t.IsOpened then st := 'open'
    else st := 'closed';
    SetLength(tasks, Length(tasks) + 1);
    tasks[High(tasks)] := SysU8(t.Name) + '|' + st;
  end;
  for i := 0 to t.Count - 1 do CollectVisibleTasks(t[i], tasks);
end;

procedure CollectSnapshot(out scene: UTF8String; out choices, tasks, nums: TU8Array;
  out resExists: Boolean; out resSize: Integer);
var
  i, j: Integer;
  n: TNumberModule;
  entries: array of TNumEntry;
  tmp: TNumEntry;
  rs: TCore_Stream;
begin
  scene := ToU8(Session.SceneText);
  SetLength(choices, Session.ChoiceCount);
  for i := 0 to Session.ChoiceCount - 1 do
    choices[i] := ToU8(Session.ChoiceText(i));

  SetLength(tasks, 0);
  if Session.Engine <> nil then
    for i := 0 to Session.Engine.Task.Count - 1 do
      CollectVisibleTasks(Session.Engine.Task[i], tasks);

  SetLength(entries, 0);
  if (Session.Runtime <> nil) and (Session.Runtime.NumberCount > 0) then
  begin
    SetLength(entries, Session.Runtime.NumberCount);
    for i := 0 to Session.Runtime.NumberCount - 1 do
    begin
      n := Session.Runtime.NumberByIndex(i);
      if n = nil then continue;
      entries[i].Key := NumNameText(n);
      entries[i].Line := entries[i].Key + '=' + NumValueText(n);
    end;
  end
  else if (Session.Engine <> nil) and (Session.Engine.Number <> nil) then
  begin
    NumList.Clear;
    Session.Engine.Number.List.GetAsList(NumList);
    SetLength(entries, NumList.Count);
    for i := 0 to NumList.Count - 1 do
    begin
      n := TNumberModule(NumList[i]);
      if n = nil then continue;
      entries[i].Key := NumNameText(n);
      entries[i].Line := entries[i].Key + '=' + NumValueText(n);
    end;
  end;

  for i := 1 to High(entries) do
  begin
    tmp := entries[i];
    j := i - 1;
    while (j >= 0) and (CompareStr(entries[j].Key, tmp.Key) > 0) do
    begin
      entries[j + 1] := entries[j];
      Dec(j);
    end;
    entries[j + 1] := tmp;
  end;
  SetLength(nums, 0);
  for i := 0 to High(entries) do
  begin
    if entries[i].Key = '' then continue;
    SetLength(nums, Length(nums) + 1);
    nums[High(nums)] := entries[i].Line;
  end;

  resExists := False;
  resSize := 0;
  try
    if Session.Engine <> nil then
    begin
      resExists := Session.Engine.ExistsResourceStream('probe.txt');
      if resExists then
      begin
        rs := Session.Engine.GetResourceStream('probe.txt');
        if rs <> nil then resSize := rs.Size;
      end;
    end;
  except
    resExists := False;
    resSize := -1;
  end;
end;

function JoinQuoted(const arr: TU8Array): UTF8String;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to High(arr) do
  begin
    if i > 0 then Result := Result + ',';
    Result := Result + J(arr[i]);
  end;
end;

procedure EmitSnapshot(const actionKind, actionLabel: UTF8String; actionIndex: Integer);
var
  scene, nodePath: UTF8String;
  choices, tasks, nums: TU8Array;
  resExists: Boolean;
  resSize: Integer;
  line: UTF8String;
begin
  CollectSnapshot(scene, choices, tasks, nums, resExists, resSize);
  if (Session.Engine <> nil) and (Session.Engine.Interactive <> nil) then
    nodePath := ToU8(Session.Engine.Interactive.Path)
  else
    nodePath := '';
  line := '{"step":' + UTF8String(IntToStr(StepNo)) +
    ',"action":' + J(actionKind) +
    ',"index":' + UTF8String(IntToStr(actionIndex)) +
    ',"label":' + J(actionLabel) +
    ',"path":' + J(nodePath) +
    ',"scene":' + J(scene) +
    ',"choices":[' + JoinQuoted(choices) + ']' +
    ',"tasks":[' + JoinQuoted(tasks) + ']' +
    ',"nums":[' + JoinQuoted(nums) + ']' +
    ',"res_exists":' + UTF8String(LowerCase(BoolToStr(resExists, True))) +
    ',"res_size":' + UTF8String(IntToStr(resSize)) + '}';
  AppendLogLine(line);
end;

function FindNumberIndex(const nm: string): Integer;
var
  i: Integer;
  n: TNumberModule;
begin
  Result := -1;
  if Session.Runtime <> nil then
  begin
    for i := 0 to Session.Runtime.NumberCount - 1 do
    begin
      n := Session.Runtime.NumberByIndex(i);
      if (n <> nil) and ((n.Name = nm) or (n.SymbolName = nm)) then
        Exit(i);
    end;
  end
  else if (Session.Engine <> nil) and (Session.Engine.Number <> nil) then
  begin
    NumList.Clear;
    Session.Engine.Number.List.GetAsList(NumList);
    for i := 0 to NumList.Count - 1 do
    begin
      n := TNumberModule(NumList[i]);
      if (n <> nil) and ((n.Name = nm) or (n.SymbolName = nm)) then
        Exit(i);
    end;
  end;
end;

procedure Run;
var
  choiceIdx, numIdx: Integer;
  actKind, actLabel: UTF8String;
  actionIndex: Integer;
  didAction: Boolean;
begin
  StepNo := 0;
  TickCount := 0;
  ChoiceCursor := 0;

  NumList := TCore_ListForObj.Create;
  ChoiceUseCount := TStringList.Create;
  ChoiceUseCount.NameValueSeparator := '=';
  ChoiceUseCount.CaseSensitive := True;
  Session := TContextRunnerSession.Create;
  try
    if not Session.LoadPath(ProjectPath) then
    begin
      WriteLn('LOAD_FAIL ', Session.LastError);
      Halt(2);
    end;
    EmitSnapshot('load', '', -1);
    WriteLn('loaded choices=', Session.ChoiceCount,
      ' numbers=', Session.NumberCount, ' tasks=', Session.TaskCount,
      ' log=', Session.Log.Count);

    while StepNo < MaxSteps do
    begin
      didAction := False;
      actKind := '';
      actLabel := '';
      actionIndex := -1;

      if ((StepNo + 1) mod 9) = 0 then
      begin
        numIdx := FindNumberIndex('NM_score');
        if (numIdx >= 0) and Session.NumberClick(numIdx) then
        begin
          actionIndex := 0;
          didAction := True;
          actKind := 'number';
          actLabel := 'NM_score';
        end;
      end;

      if (not didAction) and (((StepNo + 1) mod 4) = 0) then
      begin
        Session.Progress(0.25);
        Inc(TickCount);
        didAction := True;
        actKind := 'tick';
        actionIndex := TickCount;
        actLabel := 'dt=0.25';
      end;

      if (not didAction) and (Session.ChoiceCount > 0) then
      begin
        choiceIdx := PickChoiceIndex(Session.ChoiceCount);
        actLabel := ToU8(Session.ChoiceText(choiceIdx));
        BumpLabelClickCount(ToU8(Session.ChoiceText(choiceIdx)));
        actionIndex := choiceIdx;
        if Session.ClickChoice(choiceIdx) then
        begin
          didAction := True;
          actKind := 'choice';
        end;
      end;

      if not didAction then
      begin
        Session.Progress(0.25);
        Inc(TickCount);
        didAction := True;
        actKind := 'tick';
        actionIndex := TickCount;
        actLabel := 'dt=0.25';
      end;

      Inc(StepNo);
      EmitSnapshot(actKind, actLabel, actionIndex);
    end;

    WriteLn('done steps=', StepNo, ' choices=', Session.ChoiceCount,
      ' numbers=', Session.NumberCount, ' tasks=', Session.TaskCount,
      ' log=', Session.Log.Count);
    Session.Log.SaveToFile(TraceFile + '.sessionlog.txt');
  finally
    Session.Free;
    NumList.Free;
    ChoiceUseCount.Free;
  end;
end;

var
  i: Integer;
  a: string;
begin
  if ParamCount < 1 then
  begin
    WriteLn('usage: scenario_new <project_dir> --trace=file.jsonl [--steps=N]');
    Halt(1);
  end;
  ProjectPath := ParamStr(1);
  TraceFile := 'new_scenario.jsonl';
  MaxSteps := 300;
  for i := 2 to ParamCount do
  begin
    a := ParamStr(i);
    if Copy(a, 1, 8) = '--trace=' then TraceFile := Copy(a, 9, MaxInt)
    else if Copy(a, 1, 8) = '--steps=' then MaxSteps := StrToIntDef(Copy(a, 9, MaxInt), 300);
  end;
  OutStream := TFileStream.Create(TraceFile, fmCreate);
  try
    Run;
  finally
    OutStream.Free;
  end;
end.