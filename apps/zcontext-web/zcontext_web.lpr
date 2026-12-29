program zcontext_web;

{ Mobile Web front-end for zContextEngine.

  The game logic is still 100% Pascal: this server embeds the same
  TContextRunnerSession used by the LCL runner, CLI and MCP tools, and only
  adds a tiny HTTP/JSON layer plus static mobile pages served from
  apps/zcontext-web/web. }

{$mode delphi}{$H+}
{$CODEPAGE UTF8}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  SysUtils, Classes, SyncObjs, fpjson, jsonparser, httpdefs, fphttpserver,
  Z.ContextEngine.V2, Z.ContextRunner.Session, Z.ContextRunner.Combat, Z.ContextRunner.Embedded;

const
  DefaultPort = 8090;
  DefaultBind = '0.0.0.0';
  DefaultGame = 'games\a-dark-room';

type
  TWebHandler = class
  public
    procedure OnRequest(Sender: TObject;
      var ARequest: TFPHTTPConnectionRequest;
      var AResponse: TFPHTTPConnectionResponse);
  end;

var
  FSession: TContextRunnerSession = nil;
  FSourcePath: string = '';
  FRepoRoot: string = '';
  FWebDir: string = '';
  FSaveRoot: string = '';
  FSaveDir: string = '';
  FPort: Integer = DefaultPort;
  FPortExplicit: Boolean = False;
  FBind: string = DefaultBind;
  FEmbeddedRoot: string = '';
  FRevision: Integer = 1;
  FLastTickTime: TDateTime = 0;
  FLock: TCriticalSection = nil;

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

function ReadFileText(const AFile: string): string;
var
  fs: TFileStream;
begin
  Result := '';
  if not FileExists(AFile) then Exit;
  try
    fs := TFileStream.Create(AFile, fmOpenRead or fmShareDenyWrite);
    try
      SetLength(Result, fs.Size);
      if fs.Size > 0 then
        fs.ReadBuffer(Result[1], fs.Size);
    finally
      fs.Free;
    end;
  except
    Result := '';
  end;
end;

function ExcludedDir(const APath: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(APath);
end;

function DetectRepoRoot: string;
var
  exeDir, cand: string;
  i: Integer;
  candidates: array[0..3] of string;
begin
  exeDir := ExtractFilePath(ExecutablePathUtf8);
  candidates[0] := ExcludedDir(ExtractFileDir(ExcludedDir(exeDir)));
  candidates[1] := GetCurrentDir;
  candidates[2] := ExcludedDir(ExtractFileDir(ExcludedDir(exeDir))) + '\..';
  candidates[3] := ExeDir;
  for i := 0 to High(candidates) do
  begin
    cand := ExcludedDir(ExpandFileName(candidates[i]));
    if FileExists(cand + '\apps\zcontext-web\web\index.html') or
       FileExists(cand + '\games\a-dark-room\project.json') then
      Exit(cand);
  end;
  // 独立打包运行时 exe 所在目录就是根目录（游戏包与 web 页面与 exe 同放）。
  Result := ExcludedDir(exeDir);
end;

function ResolvePath(const ARoot, APath: string): string;
var
  exeCand: string;
begin
  if APath = '' then Exit('');
  if (Length(APath) >= 2) and (APath[2] = ':') then
    Result := ExpandFileName(APath)
  else if (Length(APath) >= 2) and (APath[1] = '\') and (APath[2] = '\') then
    Result := ExpandFileName(APath)
  else
  begin
    // 便携包：优先在 exe 同目录查找相对路径（如 wuxia.ctxpkg / web）。
    exeCand := ExcludedDir(ExtractFileDir(ExecutablePathUtf8)) + '\' + APath;
    if FileExists(exeCand) or DirectoryExists(exeCand) then
      Result := ExpandFileName(exeCand)
    else
      Result := ExpandFileName(ARoot + '\' + APath);
  end;
end;

function SanitizeSaveName(const ARaw: string): string;
var
  s: string;
  i: Integer;
  ch: Char;
begin
  s := Trim(ARaw);
  if LowerCase(Copy(s, Length(s) - 10, 11)) = '.zctxsave' then
    s := Copy(s, 1, Length(s) - 11);
  Result := '';
  for i := 1 to Length(s) do
  begin
    ch := s[i];
    if (ch in ['\', '/', ':', '*', '?', '"', '<', '>', '|']) or (Ord(ch) < 32) then
      Continue;
    Result := Result + ch;
  end;
  Result := Trim(Result);
  while (Length(Result) > 0) and (Result[Length(Result)] = '.') do
    SetLength(Result, Length(Result) - 1);
  if Length(Result) > 60 then
    Result := Copy(Result, 1, 60);
  if (Result = '') or (Result = '.') or (Result = '..') then Result := '';
end;

{$IFDEF WINDOWS}
// 控制台程序与 RTL 文件 API 使用系统 ANSI 代码页，而界面/JSON 使用 UTF-8。
// 存档名允许中文，这里在 UTF-8 与系统代码页之间做显式转换。
function ConvertTextCP(const S: string; AFromCP, AToCP: DWORD): string;
var
  w: UnicodeString;
  n: Integer;
begin
  Result := '';
  if S = '' then Exit;
  n := MultiByteToWideChar(AFromCP, 0, PAnsiChar(S), Length(S), nil, 0);
  if n <= 0 then Exit;
  SetLength(w, n);
  MultiByteToWideChar(AFromCP, 0, PAnsiChar(S), Length(S), PWideChar(w), n);
  n := WideCharToMultiByte(AToCP, 0, PWideChar(w), Length(w), nil, 0, nil, nil);
  if n <= 0 then Exit;
  SetLength(Result, n);
  WideCharToMultiByte(AToCP, 0, PWideChar(w), Length(w), PAnsiChar(Result), n, nil, nil);
end;

function Utf8NameToFs(const S: string): string;
begin
  // 程序统一使用 UTF-8 代码页，RTL 文件 API 会自行完成到 Windows 宽字符路径的转换。
  Result := S;
end;

function FsNameToUtf8(const S: string): string;
begin
  Result := S;
end;
{$ELSE}
function Utf8NameToFs(const S: string): string;
begin
  Result := S;
end;

function FsNameToUtf8(const S: string): string;
begin
  Result := S;
end;
{$ENDIF}

function SaveFilePathForName(const ACleanName: string): string;
begin
  Result := IncludeTrailingPathDelimiter(FSaveDir) + ACleanName + '.zctxsave';
end;

function BuildWebSavesObj: TJSONArray;
var
  sr: TSearchRec;
  arr: TJSONArray;
  o: TJSONObject;
  base, full: string;
  dt: TDateTime;
begin
  arr := TJSONArray.Create;
  Result := arr;
  if (FSaveDir = '') or not DirectoryExists(FSaveDir) then Exit;
  if FindFirst(IncludeTrailingPathDelimiter(FSaveDir) + '*.zctxsave', faAnyFile, sr) = 0 then
  begin
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faDirectory) <> 0) then
          Continue;
        full := IncludeTrailingPathDelimiter(FSaveDir) + sr.Name;
        base := FsNameToUtf8(sr.Name);
        if LowerCase(Copy(base, Length(base) - 8, 9)) = '.zctxsave' then
          base := Copy(base, 1, Length(base) - 9);
        o := TJSONObject.Create;
        o.Add('name', S8(base));
        o.Add('size', Integer(sr.Size));
        if FileAge(full) <> -1 then
        begin
          dt := FileDateToDateTime(FileAge(full));
          o.Add('time', S8(FormatDateTime('yyyy-mm-dd hh:nn', dt)));
        end
        else
          o.Add('time', S8(''));
        arr.Add(o);
      until FindNext(sr) <> 0;
    finally
      FindClose(sr);
    end;
  end;
end;

function ResolveLocaleDisplayPath(const APath: string): string;
begin
  Result := APath;
end;

{$IFDEF WINDOWS}
type
  PIP_ADDR_STRING_W = ^IP_ADDR_STRING_W;
  IP_ADDR_STRING_W = record
    Next: PIP_ADDR_STRING_W;
    IpAddress: array[0..15] of AnsiChar;
    IpMask: array[0..15] of AnsiChar;
    Context: DWORD;
  end;
  PIP_ADAPTER_INFO_W = ^IP_ADAPTER_INFO_W;
  IP_ADAPTER_INFO_W = record
    Next: PIP_ADAPTER_INFO_W;
    ComboIndex: DWORD;
    AdapterName: array[0..260] of AnsiChar;
    Description: array[0..132] of AnsiChar;
    AddressLength: UINT;
    Address: array[0..7] of Byte;
    Index: DWORD;
    Typ: UINT;
    DhcpEnabled: UINT;
    CurrentIpAddress: PIP_ADDR_STRING_W;
    IpAddressList: IP_ADDR_STRING_W;
    GatewayList: IP_ADDR_STRING_W;
    DhcpServer: IP_ADDR_STRING_W;
    HaveWins: BOOL;
    PrimaryWinsServer: IP_ADDR_STRING_W;
    SecondaryWinsServer: IP_ADDR_STRING_W;
    LeaseObtained: Longint;
    LeaseExpires: Longint;
  end;
function GetAdaptersInfo(AdapterInfo: PIP_ADAPTER_INFO_W; var Size: Cardinal): DWORD;
  stdcall; external 'iphlpapi.dll';
{$ENDIF}

function LocalIPv4List: TStringList;
{$IFDEF WINDOWS}
var
  size: Cardinal;
  buf: PByte;
  p: PIP_ADAPTER_INFO_W;
  ip, gw: AnsiString;
  s: string;
  hasGw: Boolean;
begin
  Result := TStringList.Create;
  try
    size := 0;
    if GetAdaptersInfo(nil, size) <> 111 {ERROR_BUFFER_OVERFLOW} then Exit;
    if size = 0 then Exit;
    GetMem(buf, size);
    try
      if GetAdaptersInfo(PIP_ADAPTER_INFO_W(buf), size) <> 0 then Exit;
      p := PIP_ADAPTER_INFO_W(buf);
      while p <> nil do
      begin
        ip := AnsiString(PAnsiChar(@p^.IpAddressList.IpAddress[0]));
        gw := AnsiString(PAnsiChar(@p^.GatewayList.IpAddress[0]));
        s := Trim(string(ip));
        hasGw := (Trim(string(gw)) <> '') and (Trim(string(gw)) <> '0.0.0.0');
        if (s <> '') and (Copy(s, 1, 4) <> '127.') and (Copy(s, 1, 8) <> '169.254.') and
           (s <> '0.0.0.0') and hasGw and (Result.IndexOf(s) < 0) then
          Result.Add(s);
        p := p^.Next;
      end;
    finally
      FreeMem(buf);
    end;
  except
  end;
end;
{$ELSE}
begin
  Result := TStringList.Create;
end;
{$ENDIF}

procedure PrintAccessURLs;
var
  ips: TStringList;
  i: Integer;
  any: Boolean;
begin
  WriteLn('------------------------------------------------------------');
  WriteLn('  zContext Web Runner is ready.');
  Flush(Output);
  if FBind = '0.0.0.0' then
  begin
    any := False;
    ips := LocalIPv4List;
    try
      for i := 0 to ips.Count - 1 do
      begin
        WriteLn('  Phone / LAN URL : http://', ips[i], ':', FPort, '/');
        any := True;
      end;
    finally
      ips.Free;
    end;
    if not any then
      WriteLn('  Phone / LAN URL : http://<this-PC-IP>:', FPort, '/');
    WriteLn('  Local URL       : http://127.0.0.1:', FPort, '/');
  end
  else
    WriteLn('  Listen URL      : http://', FBind, ':', FPort, '/');
  WriteLn('  Keep this window open. Press Ctrl+C to stop.');
  WriteLn('------------------------------------------------------------');
  Flush(Output);
end;

procedure ResetClock;
begin
  FLastTickTime := Now;
end;

procedure AdvanceClock;
var
  dt: Double;
begin
  if FSession = nil then Exit;
  dt := (Now - FLastTickTime) * 86400.0;
  FLastTickTime := Now;
  if dt <= 0 then Exit;
  { Cap catch-up after a screen-off / network pause so a returning player does
    not lose the whole fire in one poll. Steady 1s polling still runs in real time. }
  if dt > 2.0 then dt := 2.0;
  if FSession.Loaded then FSession.Progress(dt);
end;

function FeedStyleName(AStyle: TContextFeedStyle): UTF8String;
begin
  case AStyle of
    cfsNormal: Result := 'normal';
    cfsScene: Result := 'scene';
    cfsHeader: Result := 'header';
    cfsFooter: Result := 'footer';
    cfsSystem: Result := 'system';
    cfsNumberInfo: Result := 'numberInfo';
  else
    Result := 'normal';
  end;
end;

function BuildBattleSideObj(S: TCombatSideState): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('name', S8(S.Name));
  Result.Add('title', S8(S.Title));
  Result.Add('icon', S8(S.Icon));
  Result.Add('hp', S.Hp);
  Result.Add('maxHp', S.MaxHp);
  Result.Add('qi', S.Qi);
  Result.Add('maxQi', S.MaxQi);
  Result.Add('atk', S.Atk);
  Result.Add('def', S.Def);
  Result.Add('speed', S.Speed);
  Result.Add('crit', S.Crit);
  Result.Add('guard', S.Guard);
  Result.Add('stunned', S.Stunned);
  Result.Add('status', S8(S.Status));
  Result.Add('intent', S8(S.Intent));
  Result.Add('intentText', S8(S.IntentText));
  Result.Add('intentDetail', S8(S.IntentDetail));
  Result.Add('hpPercent', S.HpPercent);
end;

function ParseCanvasJson(const Raw: string): TJSONData;
begin
  Result := nil;
  if Trim(Raw) = '' then Exit;
  try
    Result := GetJSON(Raw);
    if (Result <> nil) and (Result.JSONType <> jtObject) then
      FreeAndNil(Result);
  except
    Result := nil;
  end;
end;

procedure AddCanvasField(O: TJSONObject; const Raw: string);
var
  d: TJSONData;
begin
  if O = nil then Exit;
  d := ParseCanvasJson(Raw);
  if d <> nil then
    O.Add('canvas', d)
  else
    O.Add('canvas', TJSONNull.Create);
end;

function BuildAppearanceObj: TJSONObject;
var
  a: TV2Appearance;
  po: TJSONObject;
begin
  Result := TJSONObject.Create;
  if (FSession = nil) or (FSession.Project = nil) or (FSession.Project.Appearance = nil) then
  begin
    Result.Add('skin', TJSONString.Create('ink-dark'));
    Result.Add('backgroundImage', TJSONString.Create(''));
    Result.Add('backgroundDim', 0);
    Result.Add('buttonScale', 100);
    Result.Add('minButtonHeight', 48);
    Result.Add('choiceColumns', 1);
    Result.Add('taskPanelSide', TJSONString.Create('right'));
    Exit;
  end;
  a := FSession.Project.Appearance;
  Result.Add('skin', S8(string(a.Skin)));
  po := TJSONObject.Create;
  po.Add('bg', S8(string(a.Bg)));
  po.Add('surface', S8(string(a.Surface)));
  po.Add('card', S8(string(a.Card)));
  po.Add('accent', S8(string(a.Accent)));
  po.Add('accentText', S8(string(a.AccentText)));
  po.Add('text', S8(string(a.TextColor)));
  po.Add('muted', S8(string(a.Muted)));
  po.Add('border', S8(string(a.Border)));
  po.Add('button', S8(string(a.ButtonBg)));
  po.Add('buttonText', S8(string(a.ButtonText)));
  Result.Add('palette', po);
  Result.Add('backgroundImage', S8(string(a.BackgroundImage)));
  Result.Add('backgroundDim', a.BackgroundDim);
  Result.Add('buttonScale', a.ButtonScale);
  Result.Add('minButtonHeight', a.MinButtonHeight);
  Result.Add('choiceColumns', a.ChoiceColumns);
  if Trim(string(a.TaskPanelSide)) = 'left' then
    Result.Add('taskPanelSide', TJSONString.Create('left'))
  else
    Result.Add('taskPanelSide', TJSONString.Create('right'));
end;

function BuildBattleObj(E: TCombatEngine): TJSONObject;
var
  arr: TJSONArray;
  o: TJSONObject;
  i: Integer;
  a: TCombatActionInfo;
  le: TCombatLogEntry;
  bd: TV2BattleDef;
begin
  Result := TJSONObject.Create;
  if E = nil then Exit;
  Result.Add('id', S8(E.ID));
  Result.Add('title', S8(E.Title));
  Result.Add('mode', S8(E.ModeKey));
  Result.Add('modeName', S8(E.ModeName));
  if (FSession <> nil) and (FSession.Project <> nil) then
  begin
    bd := FSession.Project.FindBattle(U8(E.ID));
    if (bd <> nil) and (Trim(string(bd.Accent)) <> '') then
      Result.Add('accent', S8(string(bd.Accent)))
    else
      Result.Add('accent', TJSONString.Create(''));
  end;
  Result.Add('description', S8(E.Description));
  Result.Add('intro', S8(E.Intro));
  Result.Add('round', E.Round);
  Result.Add('maxRounds', E.MaxRounds);
  Result.Add('phase', S8(E.PhaseText));
  Result.Add('finished', E.Finished);
  Result.Add('turnSeconds', FSession.BattleTurnSeconds);
  Result.Add('turnRemaining', FSession.BattleTurnRemainingSeconds);
  Result.Add('totalSeconds', FSession.BattleTotalRemainingSeconds);
  Result.Add('totalRemaining', FSession.BattleTotalRemainingSeconds);
  Result.Add('defaultActionId', S8(FSession.BattleDefaultActionID));
  Result.Add('defaultActionText', S8(FSession.BattleDefaultActionText));
  Result.Add('outcome', Ord(E.Outcome));
  Result.Add('outcomeText', S8(E.OutcomeText));
  Result.Add('player', BuildBattleSideObj(E.Player));
  Result.Add('enemy', BuildBattleSideObj(E.Enemy));
  arr := TJSONArray.Create;
  for i := 0 to E.ActionCount - 1 do
  begin
    a := E.ActionAt(i);
    if a = nil then Continue;
    o := TJSONObject.Create;
    o.Add('id', S8(a.ID));
    o.Add('text', S8(a.Text));
    o.Add('detail', S8(a.Detail));
    o.Add('enabled', a.Enabled);
    o.Add('sound', S8(a.Sound));
    AddCanvasField(o, FSession.BattleCanvas(a.ID));
    arr.Add(o);
  end;
  Result.Add('actions', arr);
  arr := TJSONArray.Create;
  for i := 0 to E.LogCount - 1 do
  begin
    le := E.LogAt(i);
    if le = nil then Continue;
    o := TJSONObject.Create;
    o.Add('round', le.Round);
    o.Add('kind', S8(le.Kind));
    o.Add('text', S8(le.Text));
    arr.Add(o);
  end;
  Result.Add('log', arr);
end;

function BuildMenuObj: TJSONObject;
var
  arr: TJSONArray;
  o: TJSONObject;
  i: Integer;
  m: TV2MenuDef;
begin
  Result := nil;
  if (FSession = nil) or (not FSession.MenuActive) then Exit;
  Result := TJSONObject.Create;
  Result.Add('id', S8(FSession.MenuID));
  m := nil;
  if FSession.Project <> nil then
    m := FSession.Project.FindMenu(U8(FSession.MenuID));
  if (m <> nil) and (Trim(string(m.Accent)) <> '') then
    Result.Add('accent', S8(string(m.Accent)))
  else
    Result.Add('accent', TJSONString.Create(''));
  Result.Add('title', S8(FSession.MenuTitle));
  Result.Add('subtitle', S8(FSession.MenuSubtitle));
  Result.Add('timeoutSeconds', FSession.MenuTimeoutSeconds);
  Result.Add('remainingSeconds', FSession.MenuRemainingSeconds);
  Result.Add('defaultText', S8(FSession.MenuDefaultText));
  Result.Add('compact', FSession.MenuCompact);
  Result.Add('displayMode', S8(FSession.MenuDisplayMode));
  Result.Add('questionImage', S8(FSession.MenuQuestionImage));
  Result.Add('questionVideo', S8(FSession.MenuQuestionVideo));
  Result.Add('questionSound', S8(FSession.MenuQuestionSound));
  arr := TJSONArray.Create;
  for i := 0 to FSession.MenuItemCount - 1 do
  begin
    o := TJSONObject.Create;
    o.Add('index', i);
    o.Add('id', S8(FSession.MenuItemID(i)));
    o.Add('text', S8(FSession.MenuItemText(i)));
    o.Add('detail', S8(FSession.MenuItemDetail(i)));
    o.Add('icon', S8(FSession.MenuItemIcon(i)));
    o.Add('action', S8(FSession.MenuItemAction(i)));
    o.Add('sound', S8(FSession.MenuItemSound(i)));
    o.Add('disabled', FSession.MenuItemDisabled(i));
    AddCanvasField(o, FSession.MenuCanvas(i));
    arr.Add(o);
  end;
  Result.Add('items', arr);
end;

function BuildAudioObj: TJSONObject;
var
  arr: TJSONArray;
  o: TJSONObject;
  i: Integer;
begin
  Result := TJSONObject.Create;
  Result.Add('seq', FSession.AudioSeq);
  Result.Add('bgm', S8(FSession.CurrentBgm));
  arr := TJSONArray.Create;
  if FSession <> nil then
    for i := 0 to FSession.AudioCueCount - 1 do
    begin
      o := TJSONObject.Create;
      o.Add('seq', FSession.AudioCueSeq(i));
      o.Add('kind', S8(FSession.AudioCueKind(i)));
      o.Add('file', S8(FSession.AudioCueFile(i)));
      arr.Add(o);
    end;
  Result.Add('cues', arr);
end;

function BuildStateObj: TJSONObject;
var
  arr: TJSONArray;
  i: Integer;
  o: TJSONObject;
  it: TContextFeedItem;
  topTask: string;
  mo, bo: TJSONObject;
  allDone: Boolean;
begin
  Result := TJSONObject.Create;
  Result.Add('rev', FRevision);
  if FSession = nil then
  begin
    Result.Add('loaded', False);
    Exit;
  end;

  Result.Add('loaded', FSession.Loaded);
  Result.Add('title', S8(FSession.Title));
  Result.Add('author', S8(FSession.ModuleAuthor));
  Result.Add('web', S8(FSession.ModuleWeb));
  Result.Add('welcome', S8(FSession.ModuleWelcome));
  Result.Add('header', S8(FSession.HeaderText));
  Result.Add('currentTask', S8(FSession.CurrentTaskText));
  topTask := Trim(FSession.CurrentTaskText);
  if topTask = '' then topTask := Trim(FSession.HeaderText);
  if topTask = '' then topTask := U8('暂无任务');
  Result.Add('topTask', S8(topTask));
  Result.Add('scene', S8(FSession.SceneText));
  Result.Add('hasScripts', FSession.HasScripts);
  Result.Add('calls', FSession.ExecutedCalls);
  Result.Add('canSave', FSession.CanSave);
  Result.Add('lastError', S8(FSession.LastError));
  Result.Add('fullscreenActive', FSession.FullscreenActive);
  Result.Add('fullscreenKind', S8(FSession.FullscreenKind));
  Result.Add('fullscreenNoticeSeq', FSession.FullscreenNoticeSeq);
  Result.Add('sceneTimeoutSeconds', FSession.SceneTimeoutSeconds);
  Result.Add('sceneRemainingSeconds', FSession.SceneTimeoutRemainingSeconds);
  Result.Add('sceneTimeoutText', S8(FSession.SceneTimeoutText));
  Result.Add('autoNotice', S8(FSession.AutoNotice));
  Result.Add('autoNoticeSeq', FSession.AutoNoticeSeq);
  Result.Add('historyEnabled', FSession.ClickHistoryEnabled);
  Result.Add('historyCount', FSession.ClickHistoryCount);

  arr := TJSONArray.Create;
  for i := 0 to FSession.ChoiceCount - 1 do
  begin
    o := TJSONObject.Create;
    o.Add('index', i);
    o.Add('text', S8(FSession.ChoiceText(i)));
    o.Add('detail', S8(FSession.ChoiceDetail(i)));
    o.Add('visible', FSession.ChoiceVisible(i));
    o.Add('back', FSession.ChoiceIsPopupBack(i));
    AddCanvasField(o, FSession.ChoiceCanvas(i));
    arr.Add(o);
  end;
  Result.Add('choices', arr);
  Result.Add('choiceColumns', FSession.ChoiceColumns);
  Result.Add('appearance', BuildAppearanceObj);

  arr := TJSONArray.Create;
  for i := 0 to FSession.OpenNumberCount - 1 do
  begin
    o := TJSONObject.Create;
    o.Add('index', i);
    o.Add('group', S8(FSession.OpenNumberGroup(i)));
    o.Add('name', S8(FSession.OpenNumberName(i)));
    o.Add('value', S8(FSession.OpenNumberValue(i)));
    o.Add('desc', S8(FSession.OpenNumberDesc(i)));
    o.Add('clickable', FSession.OpenNumberClickable(i));
    o.Add('display', S8(FSession.OpenNumberDisplay(i)));
    o.Add('min', FSession.OpenNumberRangeMin(i));
    o.Add('max', FSession.OpenNumberRangeMax(i));
    o.Add('ratio', FSession.OpenNumberRatio(i));
    o.Add('isOn', FSession.OpenNumberIsOn(i));
    o.Add('imageOn', S8(FSession.OpenNumberImageOn(i)));
    o.Add('imageOff', S8(FSession.OpenNumberImageOff(i)));
    o.Add('onText', S8(FSession.OpenNumberOnText(i)));
    o.Add('offText', S8(FSession.OpenNumberOffText(i)));
    arr.Add(o);
  end;
  Result.Add('openNumbers', arr);
  Result.Add('webSaves', BuildWebSavesObj);

  arr := TJSONArray.Create;
  for i := 0 to FSession.TaskCount - 1 do
  begin
    if not FSession.TaskStarted(i) then Continue;
    o := TJSONObject.Create;
    o.Add('text', S8(FSession.TaskText(i)));
    o.Add('detail', S8(FSession.TaskDetail(i)));
    arr.Add(o);
  end;
  Result.Add('tasks', arr);

  allDone := FSession.TaskCount > 0;
  for i := 0 to FSession.TaskCount - 1 do
    if not FSession.TaskFinished(i) then
    begin
      allDone := False;
      Break;
    end;
  Result.Add('allTasksFinished', allDone);

  arr := TJSONArray.Create;
  for i := 0 to FSession.FeedCount - 1 do
  begin
    it := FSession.FeedItem(i);
    if it = nil then Continue;
    o := TJSONObject.Create;
    o.Add('index', i);
    o.Add('kind', S8(FSession.FeedKindName(i)));
    o.Add('style', TJSONString.Create(FeedStyleName(it.Style)));
    o.Add('title', S8(FSession.FeedTitle(i)));
    o.Add('body', S8(FSession.FeedBody(i)));
    o.Add('text', S8(it.Text));
    o.Add('left', S8(it.LeftText));
    o.Add('clickText', S8(it.ClickText));
    o.Add('right', S8(it.RightText));
    o.Add('top', S8(it.TopText));
    o.Add('bottom', S8(it.BottomText));
    o.Add('image', S8(it.ImageFile));
    o.Add('video', S8(it.VideoFile));
    o.Add('fullscreen', it.MediaFullscreen);
    o.Add('progress', FSession.FeedProgress(i));
    o.Add('click', FSession.FeedHasClick(i));
    o.Add('dynamic', it.Dynamic);
    arr.Add(o);
  end;
  Result.Add('feed', arr);

  arr := TJSONArray.Create;
  for i := 1 to ContextRunnerSlotCount do
  begin
    o := TJSONObject.Create;
    o.Add('slot', i);
    o.Add('exists', FSession.SlotExists(i));
    o.Add('info', S8(FSession.SlotInfo(i)));
    arr.Add(o);
  end;
  Result.Add('slots', arr);

  Result.Add('audio', BuildAudioObj);
  mo := BuildMenuObj;
  if mo <> nil then
    Result.Add('menu', mo)
  else
    Result.Add('menu', TJSONNull.Create);
  bo := nil;
  if FSession.Battle <> nil then
    bo := BuildBattleObj(FSession.Battle);
  if bo <> nil then
    Result.Add('battle', bo)
  else
    Result.Add('battle', TJSONNull.Create);
end;

function StateJson: UTF8String;
var
  o: TJSONObject;
begin
  o := BuildStateObj;
  try
    o.Add('ok', True);
    Result := UTF8String(o.AsJSON);
  finally
    o.Free;
  end;
end;

function ErrorJson(const AError: string): UTF8String;
var
  o: TJSONObject;
begin
  o := TJSONObject.Create;
  try
    o.Add('ok', False);
    o.Add('error', S8(AError));
    Result := UTF8String(o.AsJSON);
  finally
    o.Free;
  end;
end;

function MessageJson(const AMessage: string; AOk: Boolean = True): UTF8String;
var
  o: TJSONObject;
begin
  o := BuildStateObj;
  try
    o.Add('ok', AOk);
    if AMessage <> '' then
      o.Add('message', S8(AMessage));
    Result := UTF8String(o.AsJSON);
  finally
    o.Free;
  end;
end;

procedure SendText(var AResponse: TFPHTTPConnectionResponse; ACode: Integer;
  const AContentType, ABody: string);
begin
  AResponse.Code := ACode;
  AResponse.ContentType := AContentType;
  AResponse.CacheControl := 'no-store';
  AResponse.Content := RawByteString(ABody);
end;

procedure SendJson(var AResponse: TFPHTTPConnectionResponse; const AJson: UTF8String);
begin
  SendText(AResponse, 200, 'application/json; charset=utf-8', string(AJson));
end;

procedure ServeIndex(var AResponse: TFPHTTPConnectionResponse);
var
  html: string;
begin
  html := ReadFileText(FWebDir + '\index.html');
  if html = '' then
  begin
    SendText(AResponse, 404, 'text/plain; charset=utf-8', 'index.html not found');
    Exit;
  end;
  SendText(AResponse, 200, 'text/html; charset=utf-8', html);
end;

function ParseBodyObj(var ARequest: TFPHTTPConnectionRequest): TJSONObject;
var
  body: string;
  d: TJSONData;
begin
  Result := nil;
  body := string(ARequest.Content);
  if Trim(body) = '' then Exit;
  try
    d := GetJSON(body);
    if d = nil then Exit;
    if d.JSONType = jtObject then
      Result := TJSONObject(d)
    else
      d.Free;
  except
    Result := nil;
  end;
end;

function BodyStr(O: TJSONObject; const Name, Def: string): string;
var
  d: TJSONData;
begin
  Result := Def;
  if O = nil then Exit;
  d := O.Find(Name);
  if (d <> nil) and (d.JSONType = jtString) then
    Result := string(UTF8String(d.AsString));
end;

function BodyInt(O: TJSONObject; const Name: string; Def: Integer): Integer;
var
  d: TJSONData;
begin
  Result := Def;
  if O = nil then Exit;
  d := O.Find(Name);
  if d = nil then Exit;
  if d.JSONType = jtNumber then
    Result := d.AsInteger;
end;

function MimeForFile(const AFile: string): string;
var
  ext: string;
begin
  ext := LowerCase(ExtractFileExt(AFile));
  if (ext = '.png') then Result := 'image/png'
  else if (ext = '.jpg') or (ext = '.jpeg') then Result := 'image/jpeg'
  else if ext = '.gif' then Result := 'image/gif'
  else if ext = '.webp' then Result := 'image/webp'
  else if ext = '.svg' then Result := 'image/svg+xml'
  else if ext = '.mp3' then Result := 'audio/mpeg'
  else if ext = '.wav' then Result := 'audio/wav'
  else if ext = '.ogg' then Result := 'audio/ogg'
  else if ext = '.mp4' then Result := 'video/mp4'
  else if ext = '.webm' then Result := 'video/webm'
  else if ext = '.json' then Result := 'application/json; charset=utf-8'
  else if ext = '.html' then Result := 'text/html; charset=utf-8'
  else Result := 'application/octet-stream';
end;

function ParseByteRange(const ARange: string; ASize: Int64;
  out AStart, AEnd: Int64): Integer;
var
  s, startStr, endStr: string;
  p: Integer;
  n: Int64;
begin
  Result := 0;
  AStart := 0;
  AEnd := ASize - 1;
  if ASize <= 0 then Exit;
  s := Trim(ARange);
  if Copy(LowerCase(s), 1, 6) <> 'bytes=' then Exit;
  s := Trim(Copy(s, 7, MaxInt));
  p := Pos(',', s);
  if p > 0 then s := Trim(Copy(s, 1, p - 1));
  p := Pos('-', s);
  if p = 0 then
  begin
    Result := -1;
    Exit;
  end;
  startStr := Trim(Copy(s, 1, p - 1));
  endStr := Trim(Copy(s, p + 1, MaxInt));
  if startStr = '' then
  begin
    if (endStr = '') or (not TryStrToInt64(endStr, n)) or (n <= 0) then
    begin
      Result := -1;
      Exit;
    end;
    if n > ASize then n := ASize;
    AStart := ASize - n;
    AEnd := ASize - 1;
  end
  else
  begin
    if (not TryStrToInt64(startStr, AStart)) or (AStart < 0) then
    begin
      Result := -1;
      Exit;
    end;
    if AStart >= ASize then
    begin
      Result := -1;
      Exit;
    end;
    if endStr = '' then
      AEnd := ASize - 1
    else
    begin
      if (not TryStrToInt64(endStr, AEnd)) or (AEnd < AStart) then
      begin
        Result := -1;
        Exit;
      end;
      if AEnd >= ASize then AEnd := ASize - 1;
    end;
  end;
  Result := 1;
end;

procedure ServeResource(const ARequest: TFPHTTPConnectionRequest;
  var AResponse: TFPHTTPConnectionResponse; const ARel: string; AIsHead: Boolean);
var
  resRoot, full, rel, rangeHeader: string;
  fs: TFileStream;
  ms: TMemoryStream;
  p, rangeState: Integer;
  fileSize, rangeStart, rangeEnd, rangeLen: Int64;
begin
  rel := ARel;
  p := Pos('?', rel);
  if p > 0 then rel := Copy(rel, 1, p - 1);
  rel := StringReplace(rel, '/', '\', [rfReplaceAll]);
  rel := StringReplace(rel, '%20', ' ', [rfReplaceAll]);
  while (Length(rel) > 0) and (rel[1] = '\') do
    Delete(rel, 1, 1);
  if (rel = '') or (Pos('..', rel) > 0) then
  begin
    SendText(AResponse, 404, 'text/plain; charset=utf-8', 'resource not found');
    Exit;
  end;
  resRoot := '';
  if FSession <> nil then resRoot := FSession.ProjectDir;
  if resRoot = '' then
  begin
    if DirectoryExists(FSourcePath) then
      resRoot := ExcludeTrailingPathDelimiter(FSourcePath)
    else
      resRoot := ExcludeTrailingPathDelimiter(ExtractFileDir(FSourcePath));
  end;
  resRoot := ExcludeTrailingPathDelimiter(ExpandFileName(resRoot + '\resources'));
  full := ExpandFileName(resRoot + '\' + rel);
  if (LowerCase(Copy(full, 1, Length(resRoot))) <> LowerCase(resRoot)) or (not FileExists(full)) then
  begin
    SendText(AResponse, 404, 'text/plain; charset=utf-8', 'resource not found');
    Exit;
  end;
  fs := nil;
  ms := nil;
  try
    fs := TFileStream.Create(full, fmOpenRead or fmShareDenyWrite);
    fileSize := fs.Size;
    rangeHeader := Trim(ARequest.GetFieldByName('Range'));
    rangeState := ParseByteRange(rangeHeader, fileSize, rangeStart, rangeEnd);
    if (rangeHeader <> '') and (rangeState < 0) then
    begin
      fs.Free;
      fs := nil;
      AResponse.Code := 416;
      AResponse.ContentType := 'text/plain; charset=utf-8';
      AResponse.SetFieldByName('Accept-Ranges', 'bytes');
      AResponse.SetFieldByName('Content-Range', 'bytes */' + IntToStr(fileSize));
      AResponse.ContentLength := 0;
      AResponse.Content := '';
      Exit;
    end;
    AResponse.SetFieldByName('Accept-Ranges', 'bytes');
    AResponse.ContentType := MimeForFile(full);
    AResponse.CacheControl := 'public, max-age=3600';
    if rangeState = 1 then
    begin
      rangeLen := rangeEnd - rangeStart + 1;
      AResponse.Code := 206;
      AResponse.ContentRange := 'bytes ' + IntToStr(rangeStart) + '-' +
        IntToStr(rangeEnd) + '/' + IntToStr(fileSize);
      AResponse.ContentLength := rangeLen;
      if not AIsHead then
      begin
        ms := TMemoryStream.Create;
        fs.Position := rangeStart;
        if rangeLen > 0 then
          ms.CopyFrom(fs, rangeLen);
        ms.Position := 0;
        AResponse.ContentStream := ms;
        AResponse.FreeContentStream := True;
      end;
      fs.Free;
      fs := nil;
    end
    else
    begin
      AResponse.Code := 200;
      AResponse.ContentLength := fileSize;
      if not AIsHead then
      begin
        AResponse.ContentStream := fs;
        AResponse.FreeContentStream := True;
        fs := nil;
      end;
    end;
  except
    on E: Exception do
    begin
      if fs <> nil then fs.Free;
      if ms <> nil then ms.Free;
      if AResponse.ContentStream = nil then
        SendText(AResponse, 500, 'text/plain; charset=utf-8', 'resource error');
    end;
  end;
end;

procedure HandleRequestLocked(Sender: TObject;
  var ARequest: TFPHTTPConnectionRequest;
  var AResponse: TFPHTTPConnectionResponse);
var
  path, rawPath, method, kind, msg: string;
  saveNameRaw, saveClean, savePath: string;
  q: Integer;
  body: TJSONObject;
  idx, slot, n: Integer;
  ok: Boolean;
begin
  try
    rawPath := ARequest.URI;
    q := Pos('?', rawPath);
    if q > 0 then rawPath := Copy(rawPath, 1, q - 1);
    path := LowerCase(rawPath);
    if path = '' then path := '/';
    method := UpperCase(ARequest.Method);

    if ((method = 'GET') or (method = 'HEAD')) and (Copy(path, 1, 5) = '/res/') then
    begin
      ServeResource(ARequest, AResponse, Copy(rawPath, 6, MaxInt), method = 'HEAD');
      Exit;
    end;

    if (method = 'GET') and ((path = '/') or (path = '/index.html')) then
    begin
      ServeIndex(AResponse);
      Exit;
    end;

    if path = '/favicon.ico' then
    begin
      AResponse.Code := 204;
      AResponse.Content := '';
      Exit;
    end;

    if path = '/health' then
    begin
      SendJson(AResponse, UTF8String('{"ok":true,"app":"zcontext-web"}'));
      Exit;
    end;

    if (method = 'GET') and (path = '/api/state') then
    begin
      if ARequest.QueryFields.Values['paused'] <> '1' then
        AdvanceClock
      else
        FLastTickTime := Now;
      SendJson(AResponse, StateJson);
      Exit;
    end;

    if (method = 'GET') and (path = '/api/history') then
    begin
      if FSession = nil then
        SendText(AResponse, 200, 'application/json; charset=utf-8',
          '{"schema":"zcontext.clickhistory.v1","count":0,"events":[]}')
      else
        SendText(AResponse, 200, 'application/json; charset=utf-8',
          string(FSession.ExportClickHistoryJson));
      Exit;
    end;

    if (method = 'POST') and (path = '/api/history') then
    begin
      body := ParseBodyObj(ARequest);
      try
        kind := LowerCase(BodyStr(body, 'action', ''));
        if FSession <> nil then
        begin
          if (kind = 'on') or (kind = 'enable') then
          begin
            FSession.SetClickHistoryEnabled(True);
            msg := U8('点击历史已开启，将自动记录后续点击');
          end
          else if (kind = 'off') or (kind = 'disable') then
          begin
            FSession.SetClickHistoryEnabled(False);
            msg := U8('点击历史已关闭（已记录内容仍可导出）');
          end
          else if kind = 'clear' then
          begin
            FSession.ClearClickHistory;
            msg := U8('点击历史已清空');
          end
          else
            msg := U8('未知点击历史操作');
        end
        else
          msg := U8('会话未加载');
        Inc(FRevision);
        SendJson(AResponse, MessageJson(msg));
      finally
        body.Free;
      end;
      Exit;
    end;

    if (method = 'POST') and (path = '/api/click') then
    begin
      AdvanceClock;
      body := ParseBodyObj(ARequest);
      try
        kind := LowerCase(BodyStr(body, 'type', 'choice'));
        idx := BodyInt(body, 'index', 0);
        ok := False;
        if FSession <> nil then
        begin
          if kind = 'choice' then
            ok := FSession.ClickChoice(idx)
          else if kind = 'feed' then
            ok := FSession.ClickFeed(idx)
          else if kind = 'number' then
            ok := FSession.NumberClick(idx)
          else if kind = 'opennumber' then
            ok := FSession.ClickOpenNumber(idx)
          else if kind = 'tasktoggle' then
            ok := FSession.ToggleCurrentTaskCard;
        end;
        if ok then
        begin
          Inc(FRevision);
          SendJson(AResponse, MessageJson(''));
        end
        else
        begin
          msg := '';
          if FSession <> nil then msg := FSession.LastError;
          if msg = '' then msg := U8('操作未执行');
          SendJson(AResponse, MessageJson(msg, False));
        end;
      finally
        body.Free;
      end;
      Exit;
    end;

    if (method = 'POST') and (path = '/api/menu') then
    begin
      AdvanceClock;
      body := ParseBodyObj(ARequest);
      try
        idx := BodyInt(body, 'index', -1);
        ok := False;
        if FSession <> nil then
        begin
          if BodyStr(body, 'action', '') = 'close' then
          begin
            FSession.CloseMenuByID;
            ok := True;
          end
          else
            ok := FSession.ClickMenu(idx);
        end;
        if ok then
        begin
          Inc(FRevision);
          SendJson(AResponse, MessageJson(''));
        end
        else
        begin
          msg := '';
          if FSession <> nil then msg := FSession.LastError;
          if msg = '' then msg := U8('菜单操作未执行');
          SendJson(AResponse, MessageJson(msg, False));
        end;
      finally
        body.Free;
      end;
      Exit;
    end;

    if (method = 'POST') and (path = '/api/battle') then
    begin
      body := ParseBodyObj(ARequest);
      try
        kind := BodyStr(body, 'action', '');
        ok := False;
        if FSession <> nil then
          ok := FSession.BattleAction(kind);
        if ok then
        begin
          Inc(FRevision);
          SendJson(AResponse, MessageJson(''));
        end
        else
        begin
          msg := '';
          if FSession <> nil then msg := FSession.LastError;
          if msg = '' then msg := U8('战斗动作未执行');
          SendJson(AResponse, MessageJson(msg, False));
        end;
      finally
        body.Free;
      end;
      Exit;
    end;

    if (method = 'POST') and (path = '/api/canvas') then
    begin
      AdvanceClock;
      body := ParseBodyObj(ARequest);
      try
        ok := False;
        if FSession <> nil then
          ok := FSession.CanvasEvent(BodyStr(body, 'target', ''),
            BodyStr(body, 'event', ''), BodyStr(body, 'payload', ''));
        if ok then
        begin
          Inc(FRevision);
          SendJson(AResponse, MessageJson(''));
        end
        else
        begin
          msg := '';
          if FSession <> nil then msg := FSession.LastError;
          if msg = '' then msg := U8('按钮画布事件未执行');
          SendJson(AResponse, MessageJson(msg, False));
        end;
      finally
        body.Free;
      end;
      Exit;
    end;

    if (method = 'POST') and (path = '/api/restart') then
    begin
      ok := (FSession <> nil) and FSession.LoadPath(FSourcePath);
      ResetClock;
      if ok then
      begin
        Inc(FRevision);
        SendJson(AResponse, MessageJson(U8('已重新开始')));
      end
      else
      begin
        msg := '';
        if FSession <> nil then msg := FSession.LastError;
        if msg = '' then msg := U8('重新开始失败');
        SendJson(AResponse, MessageJson(msg, False));
      end;
      Exit;
    end;

    if (method = 'POST') and (path = '/api/clear') then
    begin
      if FSession <> nil then FSession.ClearScreen;
      Inc(FRevision);
      SendJson(AResponse, MessageJson(''));
      Exit;
    end;

    if (method = 'POST') and (path = '/api/showtasks') then
    begin
      n := 0;
      if FSession <> nil then n := FSession.ShowAllDisplayTasks;
      Inc(FRevision);
      SendJson(AResponse, MessageJson(U8('已展开所有任务')));
      Exit;
    end;

    if (method = 'POST') and ((path = '/api/save') or (path = '/api/load')) then
    begin
      body := ParseBodyObj(ARequest);
      try
        saveNameRaw := BodyStr(body, 'name', '');
        saveClean := SanitizeSaveName(saveNameRaw);
        ok := False;
        if (Trim(saveNameRaw) <> '') and (saveClean = '') then
        begin
          SendJson(AResponse, MessageJson(U8('存档名称无效，请换一个名称（不能包含 \\ / : * ? " < > |）'), False));
          Exit;
        end;
        if saveClean <> '' then
        begin
          savePath := SaveFilePathForName(Utf8NameToFs(saveClean));
          if path = '/api/save' then
          begin
            if (FSession <> nil) and (not DirectoryExists(FSaveDir)) then
              ForceDirectories(FSaveDir);
            if FSession <> nil then
              ok := FSession.SaveState(savePath);
          end
          else
          begin
            if (FSession <> nil) and FileExists(savePath) then
              ok := FSession.LoadState(savePath)
            else if FSession <> nil then
              msg := U8('未找到存档：') + saveClean + U8('.zctxsave');
          end;
          ResetClock;
          if ok then
          begin
            Inc(FRevision);
            if path = '/api/save' then
              msg := U8('进度已保存到 Web 服务同目录：') + saveClean + U8('.zctxsave')
            else
              msg := U8('已读取存档：') + saveClean;
            SendJson(AResponse, MessageJson(msg));
          end
          else
          begin
            if msg = '' then
            begin
              if FSession <> nil then msg := FSession.LastError;
              if msg = '' then
              begin
                if path = '/api/save' then msg := U8('保存失败') else msg := U8('读取失败');
              end;
            end;
            SendJson(AResponse, MessageJson(msg, False));
          end;
          Exit;
        end;
        // 兼容旧接口：未提供 name 时仍按固定存档位处理。
        slot := BodyInt(body, 'slot', 0);
        if slot <= 0 then
        begin
          SendJson(AResponse, MessageJson(U8('请输入存档名称'), False));
          Exit;
        end;
        if FSession <> nil then
        begin
          if path = '/api/save' then
            ok := FSession.SaveSlot(slot)
          else
            ok := FSession.LoadSlot(slot);
        end;
        ResetClock;
        if ok then
        begin
          Inc(FRevision);
          if path = '/api/save' then
            msg := U8('进度已保存')
          else
            msg := U8('进度已读取');
          SendJson(AResponse, MessageJson(msg));
        end
        else
        begin
          msg := '';
          if FSession <> nil then msg := FSession.LastError;
          if msg = '' then
          begin
            if path = '/api/save' then msg := U8('保存失败') else msg := U8('读取失败');
          end;
          SendJson(AResponse, MessageJson(msg, False));
        end;
      finally
        body.Free;
      end;
      Exit;
    end;

    if (method = 'POST') and (path = '/api/new') then
    begin
      body := ParseBodyObj(ARequest);
      try
        kind := BodyStr(body, 'path', '');
        if kind = '' then kind := DefaultGame;
        msg := ResolvePath(FRepoRoot, kind);
        ok := (FSession <> nil) and FSession.LoadPath(msg);
        ResetClock;
        if ok then
        begin
          FSourcePath := msg;
          Inc(FRevision);
          SendJson(AResponse, MessageJson(U8('已载入工程')));
        end
        else
        begin
          msg := '';
          if FSession <> nil then msg := FSession.LastError;
          if msg = '' then msg := U8('载入失败');
          SendJson(AResponse, MessageJson(msg, False));
        end;
      finally
        body.Free;
      end;
      Exit;
    end;

    SendJson(AResponse, ErrorJson(U8('未知接口')));
  except
    on E: Exception do
    begin
      SendJson(AResponse, ErrorJson(string(UTF8String(E.Message))));
    end;
  end;
end;

procedure TWebHandler.OnRequest(Sender: TObject;
  var ARequest: TFPHTTPConnectionRequest;
  var AResponse: TFPHTTPConnectionResponse);
var
  rawPath, path, method: string;
  q: Integer;
begin
  // 静态页面、图片/音频/视频资源与健康检查不占用会话锁：
  // 手机端下载大图/视频或播放背景音乐时，点击动作仍能立即得到响应，不会被资源请求堵住。
  rawPath := ARequest.URI;
  q := Pos('?', rawPath);
  if q > 0 then rawPath := Copy(rawPath, 1, q - 1);
  path := LowerCase(rawPath);
  if path = '' then path := '/';
  method := UpperCase(ARequest.Method);
  if (method = 'GET') and ((path = '/') or (path = '/index.html') or
    (Copy(path, 1, 5) = '/res/') or (path = '/health') or (path = '/favicon.ico')) then
  begin
    HandleRequestLocked(Sender, ARequest, AResponse);
    Exit;
  end;
  FLock.Enter;
  try
    HandleRequestLocked(Sender, ARequest, AResponse);
  finally
    FLock.Leave;
  end;
end;

procedure PrintUsage;
begin
  WriteLn('zcontext-web - Pascal mobile Web runner for zContextEngine');
  WriteLn('Usage: zcontext_web.exe [--port=8090] [--bind=0.0.0.0] [--game=games\a-dark-room] [--web-dir=...]');
end;

procedure ParseArgs;
var
  i: Integer;
  a: string;
begin
  FRepoRoot := DetectRepoRoot;
  if FEmbeddedRoot <> '' then
  begin
    FRepoRoot := FEmbeddedRoot;
    FWebDir := IncludeTrailingPathDelimiter(FEmbeddedRoot) + 'web';
    FSourcePath := IncludeTrailingPathDelimiter(FEmbeddedRoot) + 'wuxia.ctxpkg';
  end
  else
  begin
    FWebDir := FRepoRoot + '\apps\zcontext-web\web';
    FSourcePath := FRepoRoot + '\' + DefaultGame;
  end;
  for i := 1 to ParamCount do
  begin
    a := ParamStr(i);
    if (a = '--help') or (a = '-h') or (a = '/?') then
    begin
      PrintUsage;
      Halt(0);
    end
    else if Copy(a, 1, 7) = '--port=' then
    begin
      FPort := StrToIntDef(Copy(a, 8, MaxInt), DefaultPort);
      if (FPort <= 0) or (FPort > 65535) then FPort := DefaultPort;
      FPortExplicit := True;
    end
    else if Copy(a, 1, 7) = '--bind=' then
      FBind := Copy(a, 8, MaxInt)
    else if Copy(a, 1, 7) = '--game=' then
      FSourcePath := ResolvePath(FRepoRoot, Copy(a, 8, MaxInt))
    else if Copy(a, 1, 10) = '--web-dir=' then
      FWebDir := ResolvePath(FRepoRoot, Copy(a, 11, MaxInt))
    else if Copy(a, 1, 11) = '--save-dir=' then
      FSaveRoot := ResolvePath(FRepoRoot, Copy(a, 12, MaxInt));
  end;
end;

var
  Srv: TFPHTTPServer;
  Handler: TWebHandler;
  embDir, embPkg: string;
  Bound: Boolean;
begin
  SetMultiByteConversionCodePage(CP_UTF8);
  SetMultiByteFileSystemCodePage(CP_UTF8);
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  if EnsureEmbeddedPayloadExtracted(embDir, embPkg) then
  begin
    FEmbeddedRoot := embDir;
    // 优先使用载荷里的实测路径（文件名约定 wuxia.ctxpkg）
    if FileExists(embPkg) then FSourcePath := embPkg;
  end;
  ParseArgs;
  if not FileExists(FWebDir + '\index.html') then
  begin
    WriteLn('ERROR: index.html not found in ', FWebDir);
    Halt(2);
  end;
  if not FileExists(FSourcePath) and not DirectoryExists(FSourcePath) then
  begin
    WriteLn('ERROR: game path not found: ', FSourcePath);
    Halt(3);
  end;

  FSession := TContextRunnerSession.Create;
  if FSaveRoot <> '' then
    FSaveDir := ExcludeTrailingPathDelimiter(FSaveRoot)
  else
    FSaveDir := ExcludeTrailingPathDelimiter(ExtractFilePath(ExecutablePathUtf8));
  if FSaveRoot = '' then
  begin
    FSaveRoot := GetEnvironmentVariable('LOCALAPPDATA');
    if FSaveRoot <> '' then
      FSaveRoot := IncludeTrailingPathDelimiter(FSaveRoot) + 'ZContextRunner\saves-web'
    else
      FSaveRoot := FSaveDir + '\saves-web';
  end;
  FSession.SaveRootDir := FSaveRoot;
  if not FSession.LoadPath(FSourcePath) then
  begin
    WriteLn('ERROR: game load failed: ', FSession.LastError);
    FSession.Free;
    Halt(4);
  end;
  ResetClock;

  FLock := TCriticalSection.Create;
  Handler := TWebHandler.Create;
  Srv := nil;
  Bound := False;
  try
    repeat
      Srv := TFPHTTPServer.Create(nil);
      try
        Srv.QueueSize := 32;
        Srv.Threaded := True;
        Srv.OnRequest := Handler.OnRequest;
        Srv.Port := FPort;
        Srv.Active := True;
        Bound := True;
      except
        on E: Exception do
        begin
          FreeAndNil(Srv);
          if FPortExplicit or (FPort >= DefaultPort + 19) then
          begin
            WriteLn('ERROR: cannot listen on ', FBind, ':', FPort, ': ', E.Message);
            Break;
          end;
          Inc(FPort);
        end;
      end;
    until Bound;
    if Bound then
    begin
      WriteLn('zcontext-web listening on http://', FBind, ':', FPort, '/');
      WriteLn('game: ', FSourcePath);
      WriteLn('web : ', FWebDir);
      WriteLn('saves: ', FSaveDir, ' (Web 存档与服务器同目录)');
      PrintAccessURLs;
    end;
  finally
    if Srv <> nil then
    begin
      try
        Srv.Active := False;
      except
      end;
      Srv.Free;
    end;
    Handler.Free;
    if FSession <> nil then FSession.Free;
    FLock.Free;
  end;
  if not Bound then Halt(5);
end.