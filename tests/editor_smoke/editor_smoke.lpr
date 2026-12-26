program editor_smoke;

{ Headless smoke test for editor operations and structural validation.
  Usage: editor_smoke.exe <v2_project_dir> [<v2_project_dir> ...] }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  SysUtils, Classes, Variants,
  Z.ContextEngine.V2, Z.ContextEditor.Core;

var
  Fails: Integer = 0;
  Checked: Integer = 0;

procedure Fail(const Msg: string);
begin
  Inc(Fails);
  WriteLn('FAIL: ', Msg);
end;

function CountNodes(N: TV2Node): Integer;
var
  i: Integer;
begin
  Result := 1;
  for i := 0 to N.Children.Count - 1 do
    Result := Result + CountNodes(TV2Node(N.Children[i]));
end;

function CountTasks(T: TV2Task): Integer;
var
  i: Integer;
begin
  Result := 1;
  for i := 0 to T.Children.Count - 1 do
    Result := Result + CountTasks(TV2Task(T.Children[i]));
end;

function FirstInteractive(N: TV2Node): TV2Node;
var
  i: Integer;
  r: TV2Node;
begin
  if SameText(string(N.Cls), 'Interactive') then
    Exit(N);
  for i := 0 to N.Children.Count - 1 do
  begin
    r := FirstInteractive(TV2Node(N.Children[i]));
    if r <> nil then
      Exit(r);
  end;
  Result := nil;
end;

function NonEmptyFile(const FileName: string): Boolean;
var
  fs: TFileStream;
begin
  Result := False;
  if not FileExists(FileName) then
    Exit;
  try
    fs := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
    try
      Result := fs.Size > 0;
    finally
      fs.Free;
    end;
  except
    Result := False;
  end;
end;

procedure CheckSample(const Dir: string);
var
  p, p2: TV2Project;
  v: TContextValidation;
  node: TV2Node;
  task: TV2Task;
  num: TV2Number;
  unitIdx, nodesBefore, tasksBefore, numsBefore, unitsBefore: Integer;
  outPkg, rtDir: string;
  ok: Boolean;
begin
  Inc(Checked);
  p := TV2Project.Create;
  p2 := nil;
  v := nil;
  try
    try
      p.LoadJsonFile(U8Text(IncludeTrailingPathDelimiter(Dir) + 'project.json'));
    except
      on E: Exception do
      begin
        Fail(Dir + ' load: ' + E.Message);
        Exit;
      end;
    end;
    v := ValidateProject(p, U8Text(IncludeTrailingPathDelimiter(Dir) + 'resources'));
    if not v.Ok then
    begin
      Fail(Dir + ' validate errors=' + IntToStr(v.Errors.Count) + ' first=' + v.Errors[0]);
      Exit;
    end;
    if (p.Root = nil) or (p.TaskRoot = nil) then
    begin
      Fail(Dir + ' missing root/task root');
      Exit;
    end;

    nodesBefore := CountNodes(p.Root);
    tasksBefore := CountTasks(p.TaskRoot);
    numsBefore := p.Numbers.Count;
    unitsBefore := p.ScriptUnits.Count;

    node := FirstInteractive(p.Root);
    if node = nil then
    begin
      Fail(Dir + ' no Interactive node');
      Exit;
    end;
    { Add -> validate -> remove roundtrip. }
    node := AddChildNode(node);
    if node = nil then
      Fail(Dir + ' AddChildNode returned nil')
    else
    begin
      if CountNodes(p.Root) <> nodesBefore + 1 then
        Fail(Dir + ' add node count mismatch');
      if not RemoveNode(p, node) then
        Fail(Dir + ' RemoveNode failed');
      if CountNodes(p.Root) <> nodesBefore then
        Fail(Dir + ' remove node count mismatch');
    end;

    task := AddChildTask(p.TaskRoot);
    if (task = nil) or (CountTasks(p.TaskRoot) <> tasksBefore + 1) then
      Fail(Dir + ' AddChildTask failed')
    else if not RemoveTask(p, task) then
      Fail(Dir + ' RemoveTask failed')
    else if CountTasks(p.TaskRoot) <> tasksBefore then
      Fail(Dir + ' remove task count mismatch');

    num := AddNumber(p);
    if (num = nil) or (p.Numbers.Count <> numsBefore + 1) or (num.SymbolName = '') then
      Fail(Dir + ' AddNumber failed')
    else if not RemoveNumber(p, num) then
      Fail(Dir + ' RemoveNumber failed')
    else if p.Numbers.Count <> numsBefore then
      Fail(Dir + ' remove number count mismatch');

    unitIdx := p.ScriptUnits.Count;
    AddScriptUnit(p);
    if p.ScriptUnits.Count <> unitsBefore + 1 then
      Fail(Dir + ' AddScriptUnit failed')
    else if not RemoveScriptUnit(p, unitIdx) then
      Fail(Dir + ' RemoveScriptUnit failed')
    else if p.ScriptUnits.Count <> unitsBefore then
      Fail(Dir + ' remove unit count mismatch');

    { Save/reload roundtrip into an ignored out/ folder. }
    rtDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + '..\..\out\editor_smoke_rt';
    if not SaveProjectToDir(p, U8Text(rtDir)) then
      Fail(Dir + ' SaveProjectToDir failed')
    else
    begin
      p2 := TV2Project.Create;
      try
        p2.LoadJsonFile(U8Text(IncludeTrailingPathDelimiter(rtDir) + 'project.json'));
        if (p2.Title <> p.Title) or (CountNodes(p2.Root) <> nodesBefore) or
           (p2.Numbers.Count <> numsBefore) or (p2.ScriptUnits.Count <> unitsBefore) then
          Fail(Dir + ' save/reload roundtrip mismatch');
      except
        on E: Exception do
          Fail(Dir + ' reload: ' + E.Message);
      end;
    end;

    { Package output must exist and be non-empty. }
    outPkg := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + '..\..\out\editor_smoke_rt' +
      PathDelim + 'smoke.ctxpkg';
    ok := PackProjectToFile(p, U8Text(Dir), U8Text(outPkg));
    if (not ok) or not NonEmptyFile(outPkg) then
      Fail(Dir + ' PackProjectToFile failed')
    else
      DeleteFile(outPkg);

    WriteLn(Format('PASS %s nodes=%d tasks=%d numbers=%d units=%d warn=%d',
      [ExtractFileName(ExcludeTrailingPathDelimiter(Dir)), nodesBefore, tasksBefore,
       numsBefore, unitsBefore, v.Warnings.Count]));
  finally
    v.Free;
    p2.Free;
    p.Free;
  end;
end;

var
  i: Integer;
begin
  if ParamCount < 1 then
  begin
    WriteLn('usage: editor_smoke <v2_project_dir> [...]');
    Halt(2);
  end;
  for i := 1 to ParamCount do
    CheckSample(ParamStr(i));
  if Fails = 0 then
  begin
    WriteLn(Format('RESULT: PASS samples=%d fails=0', [Checked]));
    Halt(0);
  end;
  WriteLn(Format('RESULT: FAIL samples=%d fails=%d', [Checked, Fails]));
  Halt(1);
end.