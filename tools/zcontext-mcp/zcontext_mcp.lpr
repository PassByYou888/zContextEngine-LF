program zcontext_mcp;

{ Minimal stdio MCP server (JSON-RPC 2.0, newline-delimited) for zContextEngine.

  Exposes the runner session and editor core as MCP tools:
    context_open / context_scene / context_choose / context_number_click
    context_tick / context_save / context_load / context_close
    context_info / context_play / context_validate / context_pack

  stdout carries UTF-8 JSON-RPC lines only; diagnostics are intentionally
  silent so MCP hosts are not disturbed. }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

uses
  SysUtils, Classes, Variants, fpjson, jsonparser,
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  Z.ContextEngine.V2, Z.ContextEditor.Core, Z.ContextRunner.Session;

var
  FActive: TContextRunnerSession = nil;
  FActivePath: string = '';
  FBuf: array[0..8191] of Byte;
  FBufPos, FBufLen: Integer;
  FEof: Boolean;

function U8(const s: string): UTF8String;
begin
  SetLength(Result, Length(s));
  if Length(s) > 0 then
    Move(s[1], Result[1], Length(s));
end;

function S8(const s: string): TJSONString;
begin
  Result := TJSONString.Create(U8(s));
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

function JsonEscapeUtf8(const s: UTF8String): UTF8String;
var
  i: Integer;
  c: Char;
begin
  Result := '';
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
      if Ord(c) < 32 then
        Result := Result + '\u' + LowerCase(IntToHex(Ord(c), 4))
      else
        Result := Result + c;
    end;
  end;
end;

function ResponseResult(const IdJson, ResultJson: UTF8String): UTF8String;
begin
  Result := '{"jsonrpc":"2.0","id":' + IdJson + ',"result":' + ResultJson + '}';
end;

function ResponseError(const IdJson: UTF8String; Code: Integer; const Msg: UTF8String): UTF8String;
begin
  Result := '{"jsonrpc":"2.0","id":' + IdJson + ',"error":{"code":' + IntToStr(Code) +
    ',"message":"' + JsonEscapeUtf8(Msg) + '"}}';
end;

function GetObjField(O: TJSONObject; const Name: string): TJSONObject;
var
  d: TJSONData;
begin
  Result := nil;
  if O = nil then Exit;
  d := O.Find(Name);
  if (d <> nil) and (d.JSONType = jtObject) then
    Result := TJSONObject(d);
end;

function ArgStr(Args: TJSONObject; const Name: string; const Def: string = ''): string;
var
  d: TJSONData;
begin
  Result := Def;
  if Args = nil then Exit;
  d := Args.Find(Name);
  if (d <> nil) and (d.JSONType = jtString) then
    Result := string(UTF8String(d.AsString));
end;

function ArgInt(Args: TJSONObject; const Name: string; Def: Integer): Integer;
var
  d: TJSONData;
begin
  Result := Def;
  if Args = nil then Exit;
  d := Args.Find(Name);
  if d = nil then Exit;
  if d.JSONType = jtNumber then
    Result := d.AsInteger;
end;

function ArgFloat(Args: TJSONObject; const Name: string; Def: Double): Double;
var
  d: TJSONData;
begin
  Result := Def;
  if Args = nil then Exit;
  d := Args.Find(Name);
  if (d <> nil) and (d.JSONType = jtNumber) then
    Result := d.AsFloat;
end;

function BuildDataObj(S: TContextRunnerSession): TJSONObject;
var
  arr: TJSONArray;
  i: Integer;
  o: TJSONObject;
  it: TContextFeedItem;
begin
  Result := TJSONObject.Create;
  Result.Add('title', S8(S.Title));
  Result.Add('source', S8(ExtractFileName(ExcludeTrailingPathDelimiter(S.SourceName))));
  Result.Add('header', S8(S.HeaderText));
  Result.Add('currentTask', S8(S.CurrentTaskText));
  Result.Add('scene', S8(S.SceneText));
  arr := TJSONArray.Create;
  for i := 0 to S.ChoiceCount - 1 do
    arr.Add(S8(S.ChoiceText(i)));
  Result.Add('choices', arr);
  arr := TJSONArray.Create;
  for i := 0 to S.ChoiceCount - 1 do
  begin
    o := TJSONObject.Create;
    o.Add('detail', S8(S.ChoiceDetail(i)));
    o.Add('visible', S.ChoiceVisible(i));
    arr.Add(o);
  end;
  Result.Add('choiceDetails', arr);
  arr := TJSONArray.Create;
  for i := 0 to S.NumberCount - 1 do
    arr.Add(S8(S.NumberText(i)));
  Result.Add('numbers', arr);
  arr := TJSONArray.Create;
  for i := 0 to S.OpenNumberCount - 1 do
  begin
    o := TJSONObject.Create;
    o.Add('group', S8(S.OpenNumberGroup(i)));
    o.Add('name', S8(S.OpenNumberName(i)));
    o.Add('value', S8(S.OpenNumberValue(i)));
    o.Add('clickable', S.OpenNumberClickable(i));
    arr.Add(o);
  end;
  Result.Add('openNumbers', arr);
  arr := TJSONArray.Create;
  for i := 0 to S.TaskCount - 1 do
    arr.Add(S8(S.TaskText(i)));
  Result.Add('tasks', arr);
  arr := TJSONArray.Create;
  for i := 0 to S.FeedCount - 1 do
  begin
    it := S.FeedItem(i);
    o := TJSONObject.Create;
    o.Add('index', i);
    o.Add('kind', S8(S.FeedKindName(i)));
    o.Add('title', S8(S.FeedTitle(i)));
    o.Add('body', S8(S.FeedBody(i)));
    o.Add('click', S.FeedHasClick(i));
    o.Add('dynamic', it.Dynamic);
    if it.Kind = cfkTask then
      o.Add('progress', S.FeedProgress(i));
    if it.Kind = cfkImage then
      o.Add('image', S8(it.ImageFile));
    if it.Kind = cfkHighlight then
    begin
      o.Add('left', S8(it.LeftText));
      o.Add('clickText', S8(it.ClickText));
      o.Add('right', S8(it.RightText));
    end;
    arr.Add(o);
  end;
  Result.Add('feed', arr);
  Result.Add('hasScripts', S.HasScripts);
  Result.Add('calls', S.ExecutedCalls);
  arr := TJSONArray.Create;
  for i := 0 to S.Log.Count - 1 do
    arr.Add(S8(S.Log[i]));
  Result.Add('logTail', arr);
end;

function OkDataJson(Data: TJSONObject): UTF8String;
var
  o: TJSONObject;
begin
  o := TJSONObject.Create;
  o.Add('ok', True);
  o.Add('data', Data);
  Result := UTF8String(o.AsJSON);
  o.Free;
end;

function ToolResult(const Text: UTF8String; IsError: Boolean): UTF8String;
var
  o, c: TJSONObject;
  arr: TJSONArray;
begin
  o := TJSONObject.Create;
  arr := TJSONArray.Create;
  c := TJSONObject.Create;
  c.Add('type', TJSONString.Create(UTF8String('text')));
  c.Add('text', TJSONString.Create(Text));
  arr.Add(c);
  o.Add('content', arr);
  o.Add('isError', IsError);
  Result := UTF8String(o.AsJSON);
  o.Free;
end;

function ToolOk(const Text: UTF8String): UTF8String;
begin
  Result := ToolResult(Text, False);
end;

function ToolFail(const Text: UTF8String): UTF8String;
begin
  Result := ToolResult(Text, True);
end;

function ErrJson(const Text: UTF8String): UTF8String;
var
  o: TJSONObject;
begin
  o := TJSONObject.Create;
  o.Add('ok', False);
  o.Add('error', TJSONString.Create(Text));
  Result := UTF8String(o.AsJSON);
  o.Free;
end;

procedure CloseActive;
begin
  if FActive <> nil then
  begin
    FActive.Free;
    FActive := nil;
  end;
  FActivePath := '';
end;

function LoadEphemeral(const Path: string; out S: TContextRunnerSession; out Err: UTF8String): Boolean;
begin
  Result := False;
  Err := '';
  S := TContextRunnerSession.Create;
  try
    if not S.LoadPath(Path) then
    begin
      Err := U8(S.LastError);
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
      Err := U8(E.Message);
      S.Free;
      S := nil;
    end;
  end;
end;

function RequireActive(out Err: UTF8String): Boolean;
begin
  Err := '';
  if FActive = nil then
  begin
    Err := 'no active session; call context_open first';
    Exit(False);
  end;
  Result := True;
end;

function ToolInfo(Args: TJSONObject): UTF8String;
var
  path: string;
  s: TContextRunnerSession;
  err: UTF8String;
begin
  path := ArgStr(Args, 'path', '');
  if path = '' then
    Exit(ToolFail(ErrJson('missing path')));
  if not LoadEphemeral(path, s, err) then
    Exit(ToolFail(ErrJson(err)));
  try
    Result := ToolOk(OkDataJson(BuildDataObj(s)));
  finally
    s.Free;
  end;
end;

function ToolPlay(Args: TJSONObject): UTF8String;
var
  path, loadFile, saveFile, err: UTF8String;
  s: TContextRunnerSession;
  steps, choice, i, idx: Integer;
  data: TJSONObject;
  o: TJSONObject;
begin
  path := U8(ArgStr(Args, 'path', ''));
  if path = '' then
    Exit(ToolFail(ErrJson('missing path')));
  if not LoadEphemeral(string(path), s, err) then
    Exit(ToolFail(ErrJson(err)));
  try
    loadFile := U8(ArgStr(Args, 'load', ''));
    if loadFile <> '' then
      if not s.LoadState(string(loadFile)) then
        Exit(ToolFail(ErrJson('load state failed')));
    steps := ArgInt(Args, 'steps', 1);
    if steps < 0 then steps := 0;
    choice := ArgInt(Args, 'choice', 0);
    for i := 1 to steps do
    begin
      if s.ChoiceCount <= 0 then Break;
      idx := choice;
      if idx < 0 then idx := 0;
      if idx >= s.ChoiceCount then idx := s.ChoiceCount - 1;
      if not s.ClickChoice(idx) then Break;
    end;
    saveFile := U8(ArgStr(Args, 'save', ''));
    if saveFile <> '' then
      if not s.SaveState(string(saveFile)) then
        Exit(ToolFail(ErrJson('save state failed')));
    o := TJSONObject.Create;
    o.Add('ok', True);
    o.Add('steps', steps);
    data := BuildDataObj(s);
    o.Add('data', data);
    Result := ToolOk(UTF8String(o.AsJSON));
    o.Free;
  finally
    s.Free;
  end;
end;

function ToolValidate(Args: TJSONObject): UTF8String;
var
  dir: string;
  p: TV2Project;
  v: TContextValidation;
  o: TJSONObject;
  arr: TJSONArray;
  i: Integer;
begin
  dir := ArgStr(Args, 'project_dir', '');
  if dir = '' then
    Exit(ToolFail(ErrJson('missing project_dir')));
  dir := IncludeTrailingPathDelimiter(dir);
  p := TV2Project.Create;
  v := nil;
  o := nil;
  try
    try
      p.LoadJsonFile(UTF8String(dir) + UTF8String('project.json'));
      v := ValidateProject(p, UTF8String(dir + 'resources'));
      o := TJSONObject.Create;
      o.Add('ok', v.Ok);
      arr := TJSONArray.Create;
      for i := 0 to v.Errors.Count - 1 do
        arr.Add(S8(v.Errors[i]));
      o.Add('errors', arr);
      arr := TJSONArray.Create;
      for i := 0 to v.Warnings.Count - 1 do
        arr.Add(S8(v.Warnings[i]));
      o.Add('warnings', arr);
      Result := ToolOk(UTF8String(o.AsJSON));
    except
      on E: Exception do
        Result := ToolFail(ErrJson(U8(E.Message)));
    end;
  finally
    o.Free;
    v.Free;
    p.Free;
  end;
end;

function ToolPack(Args: TJSONObject): UTF8String;
var
  dir, outFile: string;
  p: TV2Project;
  v: TContextValidation;
  ok: Boolean;
  o: TJSONObject;
begin
  dir := ArgStr(Args, 'project_dir', '');
  outFile := ArgStr(Args, 'output', '');
  if (dir = '') or (outFile = '') then
    Exit(ToolFail(ErrJson('missing project_dir or output')));
  dir := IncludeTrailingPathDelimiter(dir);
  p := TV2Project.Create;
  v := nil;
  try
    try
      p.LoadJsonFile(UTF8String(dir) + UTF8String('project.json'));
      v := ValidateProject(p, UTF8String(dir + 'resources'));
      if not v.Ok then
        Exit(ToolFail(ErrJson('validation failed')));
      ok := PackProjectToFile(p, UTF8String(dir), UTF8String(outFile));
      o := TJSONObject.Create;
      o.Add('ok', ok);
      if ok then
        o.Add('output', S8(ExtractFileName(outFile)))
      else
        o.Add('error', TJSONString.Create(UTF8String('pack failed')));
      Result := ToolOk(UTF8String(o.AsJSON));
      o.Free;
    except
      on E: Exception do
        Result := ToolFail(ErrJson(U8(E.Message)));
    end;
  finally
    v.Free;
    p.Free;
  end;
end;

function ToolOpen(Args: TJSONObject): UTF8String;
var
  path: string;
  s: TContextRunnerSession;
  err: UTF8String;
begin
  path := ArgStr(Args, 'path', '');
  if path = '' then
    Exit(ToolFail(ErrJson('missing path')));
  if not LoadEphemeral(path, s, err) then
    Exit(ToolFail(ErrJson(err)));
  CloseActive;
  FActive := s;
  FActivePath := path;
  Result := ToolOk(OkDataJson(BuildDataObj(FActive)));
end;

function ToolScene(Args: TJSONObject): UTF8String;
var
  err: UTF8String;
begin
  if not RequireActive(err) then
    Exit(ToolFail(ErrJson(err)));
  Result := ToolOk(OkDataJson(BuildDataObj(FActive)));
end;

function ToolChoose(Args: TJSONObject): UTF8String;
var
  err: UTF8String;
  idx: Integer;
begin
  if not RequireActive(err) then
    Exit(ToolFail(ErrJson(err)));
  idx := ArgInt(Args, 'choice', 0);
  if not FActive.ClickChoice(idx) then
    Exit(ToolFail(ErrJson(U8(FActive.LastError))));
  Result := ToolOk(OkDataJson(BuildDataObj(FActive)));
end;

function ToolNumberClick(Args: TJSONObject): UTF8String;
var
  err: UTF8String;
  idx: Integer;
begin
  if not RequireActive(err) then
    Exit(ToolFail(ErrJson(err)));
  idx := ArgInt(Args, 'index', 0);
  if not FActive.NumberClick(idx) then
    Exit(ToolFail(ErrJson(U8(FActive.LastError))));
  Result := ToolOk(OkDataJson(BuildDataObj(FActive)));
end;

function ToolOpenNumberClick(Args: TJSONObject): UTF8String;
var
  err: UTF8String;
  idx: Integer;
begin
  if not RequireActive(err) then
    Exit(ToolFail(ErrJson(err)));
  idx := ArgInt(Args, 'index', 0);
  if not FActive.ClickOpenNumber(idx) then
    Exit(ToolFail(ErrJson(U8(FActive.LastError))));
  Result := ToolOk(OkDataJson(BuildDataObj(FActive)));
end;

function ToolFeedClick(Args: TJSONObject): UTF8String;
var
  err: UTF8String;
  idx: Integer;
begin
  if not RequireActive(err) then
    Exit(ToolFail(ErrJson(err)));
  idx := ArgInt(Args, 'index', -1);
  if not FActive.ClickFeed(idx) then
  begin
    err := U8(FActive.LastError);
    if err = '' then err := 'feed item is not clickable';
    Exit(ToolFail(ErrJson(err)));
  end;
  Result := ToolOk(OkDataJson(BuildDataObj(FActive)));
end;

function ToolSlotSave(Args: TJSONObject): UTF8String;
var
  err: UTF8String;
  slot: Integer;
begin
  if not RequireActive(err) then
    Exit(ToolFail(ErrJson(err)));
  slot := ArgInt(Args, 'slot', 1);
  if not FActive.SaveSlot(slot) then
    Exit(ToolFail(ErrJson(U8(FActive.LastError))));
  Result := ToolOk(OkDataJson(BuildDataObj(FActive)));
end;

function ToolSlotLoad(Args: TJSONObject): UTF8String;
var
  err: UTF8String;
  slot: Integer;
begin
  if not RequireActive(err) then
    Exit(ToolFail(ErrJson(err)));
  slot := ArgInt(Args, 'slot', 1);
  if not FActive.LoadSlot(slot) then
    Exit(ToolFail(ErrJson(U8(FActive.LastError))));
  Result := ToolOk(OkDataJson(BuildDataObj(FActive)));
end;

function ToolTick(Args: TJSONObject): UTF8String;
var
  err: UTF8String;
  secs: Double;
begin
  if not RequireActive(err) then
    Exit(ToolFail(ErrJson(err)));
  secs := ArgFloat(Args, 'seconds', 0.05);
  if secs < 0 then secs := 0;
  FActive.Progress(secs);
  Result := ToolOk(OkDataJson(BuildDataObj(FActive)));
end;

function ToolSave(Args: TJSONObject): UTF8String;
var
  err: UTF8String;
  file_: string;
begin
  if not RequireActive(err) then
    Exit(ToolFail(ErrJson(err)));
  file_ := ArgStr(Args, 'file', '');
  if file_ = '' then
    Exit(ToolFail(ErrJson('missing file')));
  if not FActive.SaveState(file_) then
    Exit(ToolFail(ErrJson(U8(FActive.LastError))));
  Result := ToolOk(UTF8String('{"ok":true}'));
end;

function ToolLoad(Args: TJSONObject): UTF8String;
var
  err: UTF8String;
  file_: string;
begin
  if not RequireActive(err) then
    Exit(ToolFail(ErrJson(err)));
  file_ := ArgStr(Args, 'file', '');
  if file_ = '' then
    Exit(ToolFail(ErrJson('missing file')));
  if not FActive.LoadState(file_) then
    Exit(ToolFail(ErrJson(U8(FActive.LastError))));
  Result := ToolOk(OkDataJson(BuildDataObj(FActive)));
end;

function ToolClose(Args: TJSONObject): UTF8String;
begin
  CloseActive;
  Result := ToolOk(UTF8String('{"ok":true}'));
end;

function CallTool(const Name: UTF8String; Args: TJSONObject): UTF8String;
begin
  if Name = 'context_info' then
    Result := ToolInfo(Args)
  else if Name = 'context_play' then
    Result := ToolPlay(Args)
  else if Name = 'context_validate' then
    Result := ToolValidate(Args)
  else if Name = 'context_pack' then
    Result := ToolPack(Args)
  else if Name = 'context_open' then
    Result := ToolOpen(Args)
  else if Name = 'context_scene' then
    Result := ToolScene(Args)
  else if Name = 'context_choose' then
    Result := ToolChoose(Args)
  else if Name = 'context_number_click' then
    Result := ToolNumberClick(Args)
  else if Name = 'context_open_number_click' then
    Result := ToolOpenNumberClick(Args)
  else if Name = 'context_feed_click' then
    Result := ToolFeedClick(Args)
  else if Name = 'context_slot_save' then
    Result := ToolSlotSave(Args)
  else if Name = 'context_slot_load' then
    Result := ToolSlotLoad(Args)
  else if Name = 'context_tick' then
    Result := ToolTick(Args)
  else if Name = 'context_save' then
    Result := ToolSave(Args)
  else if Name = 'context_load' then
    Result := ToolLoad(Args)
  else if Name = 'context_close' then
    Result := ToolClose(Args)
  else
    Result := ToolFail(ErrJson('unknown tool: ' + Name));
end;

procedure AddTool(Arr: TJSONArray; const Name_, Desc: UTF8String; const PropsJson, RequiredJson: UTF8String);
var
  t, schema: TJSONObject;
  pj, rj: TJSONData;
begin
  t := TJSONObject.Create;
  t.Add('name', TJSONString.Create(Name_));
  t.Add('description', TJSONString.Create(Desc));
  schema := TJSONObject.Create;
  schema.Add('type', TJSONString.Create(UTF8String('object')));
  pj := GetJSON(string(PropsJson));
  if (pj <> nil) and (pj.JSONType = jtObject) then
    schema.Add('properties', pj)
  else
  begin
    pj.Free;
    schema.Add('properties', TJSONObject.Create);
  end;
  if RequiredJson <> '' then
  begin
    rj := GetJSON(string(RequiredJson));
    if (rj <> nil) and (rj.JSONType = jtArray) then
      schema.Add('required', rj)
    else
      rj.Free;
  end;
  t.Add('inputSchema', schema);
  Arr.Add(t);
end;

function BuildToolsList: UTF8String;
var
  o, res: TJSONObject;
  arr: TJSONArray;
begin
  res := TJSONObject.Create;
  arr := TJSONArray.Create;
  AddTool(arr,
    UTF8String('context_info'),
    UTF8String('读取 v2 工程或 .ctxpkg 的标题、场景、选项、数值、任务与日志，不保留会话状态。'),
    UTF8String('{"path":{"type":"string","description":"v2 工程目录或 .ctxpkg 文件路径"}}'),
    UTF8String('["path"]'));
  AddTool(arr,
    UTF8String('context_play'),
    UTF8String('临时载入工程/包并按步推进与点击选项，可选先读档再存档；返回最新场景快照。'),
    UTF8String('{"path":{"type":"string","description":"工程目录或 .ctxpkg 路径"},"steps":{"type":"integer","description":"推进步数，默认 1"},"choice":{"type":"integer","description":"每次点击的选项索引，默认 0"},"load":{"type":"string","description":"可选：先读取的存档文件"},"save":{"type":"string","description":"可选：推进后保存的存档文件"}}'),
    UTF8String('["path"]'));
  AddTool(arr,
    UTF8String('context_validate'),
    UTF8String('校验 v2 工程结构与资源，返回 ok / errors / warnings。'),
    UTF8String('{"project_dir":{"type":"string","description":"v2 工程目录"}}'),
    UTF8String('["project_dir"]'));
  AddTool(arr,
    UTF8String('context_pack'),
    UTF8String('校验 v2 工程并打包为 .ctxpkg。'),
    UTF8String('{"project_dir":{"type":"string","description":"v2 工程目录"},"output":{"type":"string","description":"输出 .ctxpkg 路径"}}'),
    UTF8String('["project_dir","output"]'));
  AddTool(arr,
    UTF8String('context_open'),
    UTF8String('打开一个工程/包并保持会话；后续 context_scene / context_choose / context_save / context_load 操作此会话。'),
    UTF8String('{"path":{"type":"string","description":"工程目录或 .ctxpkg 路径"}}'),
    UTF8String('["path"]'));
  AddTool(arr,
    UTF8String('context_scene'),
    UTF8String('读取当前会话的场景、选项、数值、任务与日志快照。'),
    UTF8String('{}'), '');
  AddTool(arr,
    UTF8String('context_choose'),
    UTF8String('在当前会话点击指定索引的可见选项并返回最新场景。'),
    UTF8String('{"choice":{"type":"integer","description":"选项索引，默认 0"}}'), '');
  AddTool(arr,
    UTF8String('context_number_click'),
    UTF8String('在当前会话触发指定索引数值模块的 DoClick 并返回最新场景。'),
    UTF8String('{"index":{"type":"integer","description":"数值模块索引，默认 0"}}'), '');
  AddTool(arr,
    UTF8String('context_open_number_click'),
    UTF8String('点击当前已打开数值状态栏中的一项（等价于旧手机运行端状态栏点击），触发其脚本回调并返回最新场景。'),
    UTF8String('{"index":{"type":"integer","description":"openNumbers 数组索引，默认 0"}}'), '');
  AddTool(arr,
    UTF8String('context_feed_click'),
    UTF8String('点击信息流中带 click=true 的高亮文字或图片行，执行旧脚本通过过程名传入的点击回调。'),
    UTF8String('{"index":{"type":"integer","description":"feed 数组索引"}}'),
    UTF8String('["index"]'));
  AddTool(arr,
    UTF8String('context_slot_save'),
    UTF8String('把当前会话保存到本地四槽存档中的指定槽位（1-4），并返回最新场景。'),
    UTF8String('{"slot":{"type":"integer","description":"槽位 1-4，默认 1"}}'), '');
  AddTool(arr,
    UTF8String('context_slot_load'),
    UTF8String('读取当前作品本地四槽存档中的指定槽位（1-4），并返回最新场景。'),
    UTF8String('{"slot":{"type":"integer","description":"槽位 1-4，默认 1"}}'), '');
  AddTool(arr,
    UTF8String('context_tick'),
    UTF8String('推进当前会话指定秒数的引擎时间并返回最新场景。'),
    UTF8String('{"seconds":{"type":"number","description":"推进秒数，默认 0.05"}}'), '');
  AddTool(arr,
    UTF8String('context_save'),
    UTF8String('保存当前会话到指定存档文件。'),
    UTF8String('{"file":{"type":"string","description":"存档文件路径"}}'),
    UTF8String('["file"]'));
  AddTool(arr,
    UTF8String('context_load'),
    UTF8String('读取指定存档到当前会话并返回最新场景。'),
    UTF8String('{"file":{"type":"string","description":"存档文件路径"}}'),
    UTF8String('["file"]'));
  AddTool(arr,
    UTF8String('context_close'),
    UTF8String('关闭当前会话并释放脚本运行时。'),
    UTF8String('{}'), '');
  res.Add('tools', arr);
  Result := UTF8String(res.AsJSON);
  res.Free;
end;

function ReadLineRaw(out Line: UTF8String): Boolean;
var
  b: Byte;
  n: DWORD;
  tmp: UTF8String;
begin
  Line := '';
  while True do
  begin
    if FBufPos >= FBufLen then
    begin
      if FEof then
        Exit(Length(Line) > 0);
      {$IFDEF MSWINDOWS}
      if (not ReadFile(GetStdHandle(STD_INPUT_HANDLE), FBuf[0], SizeOf(FBuf), n, nil)) or (n = 0) then
      begin
        FEof := True;
        Continue;
      end;
      {$ELSE}
      n := FileRead(Input, FBuf, SizeOf(FBuf));
      if n <= 0 then
      begin
        FEof := True;
        Continue;
      end;
      {$ENDIF}
      FBufLen := n;
      FBufPos := 0;
    end;
    b := FBuf[FBufPos];
    Inc(FBufPos);
    if b = 10 then
      Break;
    if b = 13 then
      Continue;
    SetLength(tmp, Length(Line) + 1);
    if Length(Line) > 0 then
      Move(Line[1], tmp[1], Length(Line));
    tmp[Length(tmp)] := AnsiChar(b);
    Line := tmp;
  end;
  Result := True;
end;

procedure HandleRequest(Line: UTF8String);
var
  req, params, args: TJSONObject;
  d: TJSONData;
  idJson, method, name_, toolResult: UTF8String;
  hasId: Boolean;
  res: TJSONObject;
  resStr: UTF8String;
begin
  if Line = '' then Exit;
  req := nil;
  try
    try
      d := GetJSON(string(Line));
    except
      on E: Exception do
      begin
        WriteUtf8Ln(ResponseError('null', -32700, U8(E.Message)));
        Exit;
      end;
    end;
    if (d = nil) or (d.JSONType <> jtObject) then
    begin
      d.Free;
      WriteUtf8Ln(ResponseError('null', -32700, UTF8String('parse error')));
      Exit;
    end;
    req := TJSONObject(d);
    try
      hasId := False;
      idJson := 'null';
      d := req.Find('id');
      if d <> nil then
      begin
        hasId := True;
        idJson := d.AsJSON;
      end;
      d := req.Find('method');
      if (d = nil) or (d.JSONType <> jtString) then
      begin
        if hasId then
          WriteUtf8Ln(ResponseError(idJson, -32600, UTF8String('invalid request')));
        Exit;
      end;
      method := UTF8String(d.AsString);
      if (Copy(method, 1, 13) = 'notifications') or (Copy(method, 1, 14) = 'notifications/') then
        Exit;
      if not hasId then
        Exit;
      params := GetObjField(req, 'params');
      if method = 'initialize' then
      begin
        res := TJSONObject.Create;
        res.Add('protocolVersion', TJSONString.Create(UTF8String('2024-11-05')));
        res.Add('capabilities', GetJSON('{"tools":{}}'));
        resStr :=
          '{"name":"zcontext-engine","version":"0.5.0"}';
        res.Add('serverInfo', GetJSON(string(resStr)));
        resStr := UTF8String(res.AsJSON);
        res.Free;
        WriteUtf8Ln(ResponseResult(idJson, resStr));
      end
      else if method = 'ping' then
        WriteUtf8Ln(ResponseResult(idJson, UTF8String('{}')))
      else if method = 'tools/list' then
        WriteUtf8Ln(ResponseResult(idJson, BuildToolsList))
      else if method = 'tools/call' then
      begin
        if params = nil then
        begin
          WriteUtf8Ln(ResponseError(idJson, -32602, UTF8String('missing params')));
          Exit;
        end;
        d := params.Find('name');
        if (d = nil) or (d.JSONType <> jtString) then
        begin
          WriteUtf8Ln(ResponseError(idJson, -32602, UTF8String('missing tool name')));
          Exit;
        end;
        name_ := UTF8String(d.AsString);
        args := GetObjField(params, 'arguments');
        toolResult := CallTool(name_, args);
        WriteUtf8Ln(ResponseResult(idJson, toolResult));
      end
      else if method = 'shutdown' then
        WriteUtf8Ln(ResponseResult(idJson, UTF8String('{}')))
      else
        WriteUtf8Ln(ResponseError(idJson, -32601, UTF8String('method not found: ') + method));
    finally
      req.Free;
    end;
  finally
  end;
end;

procedure RunServer;
var
  line: UTF8String;
begin
  while ReadLineRaw(line) do
    HandleRequest(line);
end;

begin
  {$IFDEF MSWINDOWS}
  SetConsoleOutputCP(65001);
  {$ENDIF}
  FBufPos := 0;
  FBufLen := 0;
  FEof := False;
  try
    RunServer;
  finally
    CloseActive;
  end;
end.