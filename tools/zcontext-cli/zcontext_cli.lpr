program zcontext_cli;

{ Headless command-line front-end for zContextEngine.

  Commands:
    zcontext_cli info <project_dir|package.ctxpkg>
    zcontext_cli play <project_dir|package.ctxpkg> [--steps=N] [--choice=K]
                     [--load=state] [--save=state]
    zcontext_cli validate <project_dir>
    zcontext_cli pack <project_dir> <out.ctxpkg>

  Output is UTF-8 JSON on stdout. }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  SysUtils, Classes, Variants, fpjson, jsonparser,
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  Z.ContextEngine.V2, Z.ContextEditor.Core, Z.ContextRunner.Session;

function U8(const s: string): UTF8String;
begin
  SetLength(Result, Length(s));
  if Length(s) > 0 then
    Move(s[1], Result[1], Length(s));
end;

procedure WriteUtf8Ln(const s: UTF8String);
var
  line: UTF8String;
  {$IFDEF MSWINDOWS}
  n: DWORD;
  {$ENDIF}
begin
  line := s + #13#10;
  {$IFDEF MSWINDOWS}
  WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), line[1], Length(line), n, nil);
  {$ELSE}
  Write(line);
  Flush(Output);
  {$ENDIF}
end;

function OptValue(const Name, Def: string): string;
var
  i: Integer;
  p, prefix: string;
begin
  Result := Def;
  prefix := '--' + LowerCase(Name) + '=';
  for i := 1 to ParamCount do
  begin
    p := ParamStr(i);
    if LowerCase(Copy(p, 1, Length(prefix))) = prefix then
      Result := Copy(p, Length(prefix) + 1, MaxInt);
  end;
end;

function HasOpt(const Name: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 1 to ParamCount do
    if SameText(ParamStr(i), '--' + Name) then
      Exit(True);
end;

function SceneJson(S: TContextRunnerSession; IncludeScene: Boolean): UTF8String;
var
  o: TJSONObject;
  arr: TJSONArray;
  i: Integer;
  it: TContextFeedItem;
  jo: TJSONObject;
begin
  o := TJSONObject.Create;
  try
    o.Add('title', TJSONString.Create(U8(S.Title)));
    o.Add('source', TJSONString.Create(U8(ExtractFileName(ExcludeTrailingPathDelimiter(S.SourceName)))));
    o.Add('header', TJSONString.Create(U8(S.HeaderText)));
    o.Add('currentTask', TJSONString.Create(U8(S.CurrentTaskText)));
    if IncludeScene then
      o.Add('scene', TJSONString.Create(U8(S.SceneText)))
    else
      o.Add('sceneLength', Length(S.SceneText));
    arr := TJSONArray.Create;
    for i := 0 to S.ChoiceCount - 1 do
      arr.Add(TJSONString.Create(U8(S.ChoiceText(i))));
    o.Add('choices', arr);
    arr := TJSONArray.Create;
    for i := 0 to S.NumberCount - 1 do
      arr.Add(TJSONString.Create(U8(S.NumberText(i))));
    o.Add('numbers', arr);
    arr := TJSONArray.Create;
    for i := 0 to S.OpenNumberCount - 1 do
    begin
      jo := TJSONObject.Create;
      jo.Add('group', TJSONString.Create(U8(S.OpenNumberGroup(i))));
      jo.Add('name', TJSONString.Create(U8(S.OpenNumberName(i))));
      jo.Add('value', TJSONString.Create(U8(S.OpenNumberValue(i))));
      jo.Add('clickable', S.OpenNumberClickable(i));
      arr.Add(jo);
    end;
    o.Add('openNumbers', arr);
    arr := TJSONArray.Create;
    for i := 0 to S.TaskCount - 1 do
      arr.Add(TJSONString.Create(U8(S.TaskText(i))));
    o.Add('tasks', arr);
    arr := TJSONArray.Create;
    for i := 0 to S.FeedCount - 1 do
    begin
      it := S.FeedItem(i);
      jo := TJSONObject.Create;
      jo.Add('index', i);
      jo.Add('kind', TJSONString.Create(U8(S.FeedKindName(i))));
      jo.Add('title', TJSONString.Create(U8(S.FeedTitle(i))));
      jo.Add('body', TJSONString.Create(U8(S.FeedBody(i))));
      jo.Add('click', S.FeedHasClick(i));
      jo.Add('dynamic', it.Dynamic);
      if it.Kind = cfkTask then
        jo.Add('progress', S.FeedProgress(i));
      arr.Add(jo);
    end;
    o.Add('feed', arr);
    o.Add('hasScripts', S.HasScripts);
    o.Add('calls', S.ExecutedCalls);
    arr := TJSONArray.Create;
    for i := 0 to S.Log.Count - 1 do
      arr.Add(TJSONString.Create(U8(S.Log[i])));
    o.Add('logTail', arr);
    Result := UTF8String(o.FormatJSON(DefaultFormat, 0));
  finally
    o.Free;
  end;
end;

function LoadSession(const Path: string; out S: TContextRunnerSession; out Err: string): Boolean;
begin
  Result := False;
  Err := '';
  S := TContextRunnerSession.Create;
  try
    if not S.LoadPath(Path) then
    begin
      Err := S.LastError;
      if Err = '' then
        Err := 'load failed';
      S.Free;
      S := nil;
      Exit;
    end;
    Result := True;
  except
    on E: Exception do
    begin
      Err := E.Message;
      S.Free;
      S := nil;
    end;
  end;
end;

function CmdInfo: Integer;
var
  s: TContextRunnerSession;
  err: string;
begin
  if ParamCount < 2 then
  begin
    WriteUtf8Ln('{"ok":false,"error":"missing path"}');
    Exit(2);
  end;
  if not LoadSession(ParamStr(2), s, err) then
  begin
    WriteUtf8Ln('{"ok":false,"error":"' + U8(err) + '"}');
    Exit(1);
  end;
  try
    WriteUtf8Ln('{"ok":true,"data":' + SceneJson(s, True) + '}');
    Result := 0;
  finally
    s.Free;
  end;
end;

function CmdPlay: Integer;
var
  s: TContextRunnerSession;
  err, saveFile, loadFile: string;
  steps, choice, i, idx: Integer;
  ok: Boolean;
begin
  if ParamCount < 2 then
  begin
    WriteUtf8Ln('{"ok":false,"error":"missing path"}');
    Exit(2);
  end;
  if not LoadSession(ParamStr(2), s, err) then
  begin
    WriteUtf8Ln('{"ok":false,"error":"' + U8(err) + '"}');
    Exit(1);
  end;
  try
    loadFile := OptValue('load', '');
    if loadFile <> '' then
      if not s.LoadState(loadFile) then
      begin
        WriteUtf8Ln('{"ok":false,"error":"load state failed"}');
        Exit(1);
      end;
    steps := StrToIntDef(OptValue('steps', '1'), 1);
    if steps < 0 then
      steps := 0;
    choice := StrToIntDef(OptValue('choice', '0'), 0);
    for i := 1 to steps do
    begin
      if s.ChoiceCount <= 0 then
        Break;
      idx := choice;
      if idx < 0 then
        idx := 0;
      if idx >= s.ChoiceCount then
        idx := s.ChoiceCount - 1;
      if not s.ClickChoice(idx) then
        Break;
    end;
    saveFile := OptValue('save', '');
    if saveFile <> '' then
    begin
      ok := s.SaveState(saveFile);
      if not ok then
      begin
        WriteUtf8Ln('{"ok":false,"error":"save state failed"}');
        Exit(1);
      end;
    end;
    WriteUtf8Ln('{"ok":true,"steps":' + IntToStr(steps) + ',"data":' + SceneJson(s, True) + '}');
    Result := 0;
  finally
    s.Free;
  end;
end;

function CmdValidate: Integer;
var
  p: TV2Project;
  v: TContextValidation;
  o: TJSONObject;
  arr: TJSONArray;
  i: Integer;
  dir: string;
begin
  if ParamCount < 2 then
  begin
    WriteUtf8Ln('{"ok":false,"error":"missing project directory"}');
    Exit(2);
  end;
  dir := IncludeTrailingPathDelimiter(ParamStr(2));
  p := TV2Project.Create;
  v := nil;
  o := TJSONObject.Create;
  try
    try
      p.LoadJsonFile(UTF8String(dir) + UTF8String('project.json'));
      v := ValidateProject(p, UTF8String(dir + 'resources'));
      o.Add('ok', v.Ok);
      arr := TJSONArray.Create;
      for i := 0 to v.Errors.Count - 1 do
        arr.Add(TJSONString.Create(U8(v.Errors[i])));
      o.Add('errors', arr);
      arr := TJSONArray.Create;
      for i := 0 to v.Warnings.Count - 1 do
        arr.Add(TJSONString.Create(U8(v.Warnings[i])));
      o.Add('warnings', arr);
      WriteUtf8Ln(UTF8String(o.FormatJSON(DefaultFormat, 0)));
      if v.Ok then
        Result := 0
      else
        Result := 1;
    except
      on E: Exception do
      begin
        WriteUtf8Ln('{"ok":false,"error":"' + U8(E.Message) + '"}');
        Result := 1;
      end;
    end;
  finally
    o.Free;
    v.Free;
    p.Free;
  end;
end;

function CmdPack: Integer;
var
  p: TV2Project;
  v: TContextValidation;
  dir, outFile: string;
  ok: Boolean;
begin
  if ParamCount < 3 then
  begin
    WriteUtf8Ln('{"ok":false,"error":"usage: pack <project_dir> <out.ctxpkg>"}');
    Exit(2);
  end;
  dir := IncludeTrailingPathDelimiter(ParamStr(2));
  outFile := ParamStr(3);
  p := TV2Project.Create;
  v := nil;
  try
    try
      p.LoadJsonFile(UTF8String(dir) + UTF8String('project.json'));
      v := ValidateProject(p, UTF8String(dir + 'resources'));
      if not v.Ok then
      begin
        WriteUtf8Ln('{"ok":false,"error":"validation failed","errors":' + IntToStr(v.Errors.Count) + '}');
        Exit(1);
      end;
      ok := PackProjectToFile(p, UTF8String(dir), UTF8String(outFile));
      if ok then
      begin
        WriteUtf8Ln('{"ok":true,"output":"' + U8(ExtractFileName(outFile)) + '"}');
        Result := 0;
      end
      else
      begin
        WriteUtf8Ln('{"ok":false,"error":"pack failed"}');
        Result := 1;
      end;
    except
      on E: Exception do
      begin
        WriteUtf8Ln('{"ok":false,"error":"' + U8(E.Message) + '"}');
        Result := 1;
      end;
    end;
  finally
    v.Free;
    p.Free;
  end;
end;

function VersionJson: UTF8String;
begin
  Result := '{"ok":true,"name":"zcontext_cli","version":"0.4.0","commands":["info","play","validate","pack"]}';
end;

var
  cmd: string;
begin
  {$IFDEF MSWINDOWS}
  SetConsoleOutputCP(65001);
  {$ENDIF}
  if ParamCount < 1 then
  begin
    WriteUtf8Ln('{"ok":false,"error":"usage: zcontext_cli <info|play|validate|pack> ..."}');
    Halt(2);
  end;
  cmd := LowerCase(ParamStr(1));
  if cmd = 'info' then
    Halt(CmdInfo)
  else if cmd = 'play' then
    Halt(CmdPlay)
  else if cmd = 'validate' then
    Halt(CmdValidate)
  else if cmd = 'pack' then
    Halt(CmdPack)
  else if (cmd = 'version') or (cmd = '--version') then
  begin
    WriteUtf8Ln(VersionJson);
    Halt(0);
  end
  else
  begin
    WriteUtf8Ln('{"ok":false,"error":"unknown command"}');
    Halt(2);
  end;
end.