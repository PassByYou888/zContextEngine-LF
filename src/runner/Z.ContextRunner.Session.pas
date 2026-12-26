{ Reusable headless game session for the generic context engine runner.

  Loads either a migrated v2 project directory (project.json + resources +
  Z.PascalScript scripts) or a compiled .ctxpkg package, drives the engine
  lifecycle, exposes current scene text / choices / numbers / tasks, and
  saves or loads state through explicit file paths. }

unit Z.ContextRunner.Session;

{$mode delphi}{$H+}
{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Variants,
  Z.Core, Z.MemoryStream, Z.PascalStrings, Z.UPascalStrings,
  Z.ContextEngine.V2,
  Z.ContextEngine.Interface_LIB,
  Z.ContextEngine.Node,
  Z.ContextEngine.InteractiveNode,
  Z.ContextEngine.Task,
  Z.ContextEngine.NM_LIB,
  Z.ContextEngine.ScriptRewriter,
  Z.ContextEngine.ScriptHost;

type
  TContextRunnerSession = class
  private
    FSourceName: string;
    FIsProject: Boolean;
    FProject: TV2Project;
    FPackage: TMS64;
    FEngine: TContextInterfaceDataEngine;
    FRuntime: TContextScriptRuntime;
    FLog: TStringList;
    FSceneText: string;
    FNumbers: TCore_ListForObj;
    FTasks: TList;
    FLastError: string;
    FExecutedCalls: Integer;
    FScriptErrorCount: Integer;
    procedure SyncScriptErrors;
    procedure ClearLoaded;
    procedure AttachEvents;
    procedure DetachEvents;
    procedure PostText(Sender: TContextInterfaceDataEngine; Textinfo: SystemString);
    procedure PostObjectText(Sender: TContextInterfaceDataEngine; Obj: TCore_Object; Textinfo: SystemString);
    procedure PostHighlight(Sender: TContextInterfaceDataEngine; LeftTextinfo, ClickText, RightTextInfo: SystemString;
      DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
    procedure PostObjectHighlight(Sender: TContextInterfaceDataEngine; Obj: TCore_Object;
      LeftTextinfo, ClickText, RightTextInfo: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
    procedure PostImage(Sender: TContextInterfaceDataEngine; TopText, ImageFileName, BottomText: SystemString;
      DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
    procedure PostObjectImage(Sender: TContextInterfaceDataEngine; Obj: TCore_Object;
      TopText, ImageFileName, BottomText: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
    procedure AppendLog(const s: string);
    procedure RebuildLists;
    procedure RefreshScene;
    function BuildRuntimeAndRun: Boolean;
    function GetTitle: string;
  public
    constructor Create;
    destructor Destroy; override;
    function LoadProject(const ADir: string): Boolean;
    function LoadPackage(const AFile: string): Boolean;
    function LoadPath(const APath: string): Boolean;
    procedure Progress(ADeltaTime: Double);
    procedure Refresh;
    function ClickChoice(AIndex: Integer): Boolean;
    function NumberClick(AIndex: Integer): Boolean;
    function SaveState(const AFile: string): Boolean;
    function LoadState(const AFile: string): Boolean;

    function ChoiceCount: Integer;
    function ChoiceText(AIndex: Integer): string;
    function NumberCount: Integer;
    function NumberText(AIndex: Integer): string;
    function TaskCount: Integer;
    function TaskText(AIndex: Integer): string;
    function TaskDetail(AIndex: Integer): string;
    function ModuleAuthor: string;
    function ModuleWeb: string;
    function ModuleWelcome: string;

    property Loaded: Boolean read FIsProject;
    property SourceName: string read FSourceName;
    property LastError: string read FLastError;
    property SceneText: string read FSceneText;
    property Log: TStringList read FLog;
    property Engine: TContextInterfaceDataEngine read FEngine;
    property Runtime: TContextScriptRuntime read FRuntime;
    property ExecutedCalls: Integer read FExecutedCalls;
    property Title: string read GetTitle;
    function HasScripts: Boolean;
  end;

function RunnerSysToUtf8(const s: SystemString): string;

implementation

function U8FromSys(const s: SystemString): UTF8String;
begin
  SetLength(Result, Length(s));
  if Length(s) > 0 then
    Move(s[1], Result[1], Length(s));
end;

function U8FromStr(const s: string): UTF8String;
begin
  SetLength(Result, Length(s));
  if Length(s) > 0 then
    Move(s[1], Result[1], Length(s));
end;

function U8Var(const v: Variant): UTF8String;
begin
  if VarIsFloat(v) then
    Result := UTF8String(IntToStr(Round(Double(v))))
  else if VarIsNull(v) or VarIsEmpty(v) then
    Result := ''
  else if VarIsStr(v) then
    Result := UTF8Encode(VarToWideStr(v))
  else
    Result := U8FromStr(VarToStr(v));
end;

function RawToStr(const u: UTF8String): string;
begin
  SetLength(Result, Length(u));
  if Length(u) > 0 then
    Move(u[1], Result[1], Length(u));
end;

function RunnerSysToUtf8(const s: SystemString): string;
begin
  Result := RawToStr(U8FromSys(s));
end;

function RunnerVarToUtf8(const v: Variant): string;
begin
  Result := RawToStr(U8Var(v));
end;

constructor TContextRunnerSession.Create;
begin
  inherited Create;
  FLog := TStringList.Create;
  FNumbers := TCore_ListForObj.Create;
  FTasks := TList.Create;
end;

destructor TContextRunnerSession.Destroy;
begin
  ClearLoaded;
  DisposeObject(FNumbers);
  FTasks.Free;
  FLog.Free;
  inherited Destroy;
end;

procedure TContextRunnerSession.ClearLoaded;
begin
  DetachEvents;
  if FEngine <> nil then
  begin
    FEngine.Free;
    FEngine := nil;
  end;
  if FRuntime <> nil then
  begin
    FRuntime.Free;
    FRuntime := nil;
  end;
  if FPackage <> nil then
  begin
    FPackage.Free;
    FPackage := nil;
  end;
  if FProject <> nil then
  begin
    FProject.Free;
    FProject := nil;
  end;
  FNumbers.Clear;
  FTasks.Clear;
  FSceneText := '';
  FIsProject := False;
  FExecutedCalls := 0;
  FScriptErrorCount := 0;
end;

procedure TContextRunnerSession.AttachEvents;
begin
  if FEngine = nil then Exit;
  FEngine.OnPostTextInfo := PostText;
  FEngine.OnPostObjectTextInfo := PostObjectText;
  FEngine.OnPostHighlightText := PostHighlight;
  FEngine.OnPostObjectHighlightText := PostObjectHighlight;
  FEngine.OnPostImage := PostImage;
  FEngine.OnPostObjectImage := PostObjectImage;
end;

procedure TContextRunnerSession.DetachEvents;
begin
  if FEngine = nil then Exit;
  FEngine.OnPostTextInfo := nil;
  FEngine.OnPostObjectTextInfo := nil;
  FEngine.OnPostHighlightText := nil;
  FEngine.OnPostObjectHighlightText := nil;
  FEngine.OnPostImage := nil;
  FEngine.OnPostObjectImage := nil;
end;

procedure TContextRunnerSession.AppendLog(const s: string);
begin
  if s <> '' then
    FLog.Add(s);
end;

procedure TContextRunnerSession.SyncScriptErrors;
begin
  if FRuntime = nil then
  begin
    FScriptErrorCount := 0;
    Exit;
  end;
  while FScriptErrorCount < FRuntime.Errors.Count do
  begin
    AppendLog(RawToStr(UTF8String('脚本错误: ') + U8FromSys(FRuntime.Errors[FScriptErrorCount])));
    Inc(FScriptErrorCount);
  end;
end;

procedure TContextRunnerSession.PostText(Sender: TContextInterfaceDataEngine; Textinfo: SystemString);
begin
  AppendLog(RunnerSysToUtf8(Textinfo));
end;

procedure TContextRunnerSession.PostObjectText(Sender: TContextInterfaceDataEngine; Obj: TCore_Object; Textinfo: SystemString);
begin
  AppendLog(RunnerSysToUtf8(Textinfo));
end;

procedure TContextRunnerSession.PostHighlight(Sender: TContextInterfaceDataEngine; LeftTextinfo, ClickText, RightTextInfo: SystemString;
  DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  AppendLog(RunnerSysToUtf8(LeftTextinfo + ClickText + RightTextInfo));
end;

procedure TContextRunnerSession.PostObjectHighlight(Sender: TContextInterfaceDataEngine; Obj: TCore_Object;
  LeftTextinfo, ClickText, RightTextInfo: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  AppendLog(RunnerSysToUtf8(LeftTextinfo + ClickText + RightTextInfo));
end;

procedure TContextRunnerSession.PostImage(Sender: TContextInterfaceDataEngine; TopText, ImageFileName, BottomText: SystemString;
  DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  AppendLog(RawToStr(UTF8String('[图片] ') + U8FromSys(TopText + ImageFileName + BottomText)));
end;

procedure TContextRunnerSession.PostObjectImage(Sender: TContextInterfaceDataEngine; Obj: TCore_Object;
  TopText, ImageFileName, BottomText: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  AppendLog(RawToStr(UTF8String('[图片] ') + U8FromSys(TopText + ImageFileName + BottomText)));
end;

procedure TContextRunnerSession.RebuildLists;
var
  i: Integer;
  n: TNumberModule;
  t: TTaskBase;
begin
  FNumbers.Clear;
  if (FRuntime <> nil) and (FRuntime.NumberCount > 0) then
  begin
    for i := 0 to FRuntime.NumberCount - 1 do
      FNumbers.Add(TObject(FRuntime.NumberByIndex(i)));
  end
  else if (FEngine <> nil) and (FEngine.Number <> nil) then
    FEngine.Number.List.GetAsList(FNumbers);

  FTasks.Clear;
  if (FEngine <> nil) and (FEngine.Task <> nil) then
  begin
    for i := 0 to FEngine.Task.Count - 1 do
    begin
      t := FEngine.Task[i];
      if (t <> nil) and t.Visible then
        FTasks.Add(t);
    end;
  end;
end;

procedure TContextRunnerSession.RefreshScene;
begin
  if FEngine <> nil then
    FSceneText := RunnerSysToUtf8(FEngine.InteractiveText)
  else
    FSceneText := '';
end;

procedure TContextRunnerSession.Refresh;
begin
  RebuildLists;
  RefreshScene;
end;

function TContextRunnerSession.BuildRuntimeAndRun: Boolean;
var
  stage: string;
begin
  Result := False;
  stage := 'create runtime';
  try
    FRuntime := TContextScriptRuntime.Create(FEngine, FProject);
    stage := 'runtime build';
    FRuntime.Build;
    FScriptErrorCount := 0;
    SyncScriptErrors;
    FExecutedCalls := FRuntime.ExecutedCalls;
    stage := 'engine install';
    FEngine.Install;
    stage := 'engine loaded';
    FEngine.Loaded;
    stage := 'engine update';
    FEngine.Update;
    stage := 'refresh';
    Refresh;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := stage + ': ' + E.Message;
      AppendLog(RawToStr(UTF8String('加载失败: ') + U8FromStr(FLastError)));
      Result := False;
    end;
  end;
end;
function TContextRunnerSession.LoadProject(const ADir: string): Boolean;
var
  dir, projFile, stage: string;
begin
  Result := False;
  FLastError := '';
  stage := 'begin';
  ClearLoaded;
  FLog.Clear;
  dir := IncludeTrailingPathDelimiter(ADir);
  projFile := dir + 'project.json';
  if not FileExists(projFile) then
  begin
    FLastError := RawToStr(UTF8String('未找到 project.json: ') + U8FromStr(projFile));
    Exit;
  end;
  try
    stage := 'create project';
    FSourceName := ADir;
    FProject := TV2Project.Create;
    stage := 'load json';
    FProject.LoadJsonFile(UTF8String(projFile));
    stage := 'pack';
    FPackage := TMS64.Create;
    FProject.Pack(UTF8String(dir + 'resources'), FPackage);
    FPackage.Position := 0;
    stage := 'create engine';
    FEngine := TContextInterfaceDataEngine.Create(FPackage);
    stage := 'attach events';
    AttachEvents;
    stage := 'build runtime and run';
    if not BuildRuntimeAndRun then
      Exit;
    FIsProject := True;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := stage + ': ' + E.Message;
      AppendLog(RawToStr(UTF8String('加载失败: ') + U8FromStr(FLastError)));
      Result := False;
    end;
  end;
end;

function TContextRunnerSession.LoadPackage(const AFile: string): Boolean;
begin
  Result := False;
  FLastError := '';
  ClearLoaded;
  FLog.Clear;
  if not FileExists(AFile) then
  begin
    FLastError := RawToStr(UTF8String('未找到游戏包: ') + U8FromStr(AFile));
    Exit;
  end;
  try
    FSourceName := AFile;
    FPackage := TMS64.Create;
    FPackage.LoadFromFile(UTF8String(AFile));
    FPackage.Position := 0;
    FEngine := TContextInterfaceDataEngine.Create(FPackage);
    AttachEvents;
    FEngine.Install;
    FEngine.Loaded;
    FEngine.Update;
    Refresh;
    FIsProject := True;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      AppendLog(RawToStr(UTF8String('加载失败: ') + U8FromStr(E.Message)));
      Result := False;
    end;
  end;
end;

function TContextRunnerSession.LoadPath(const APath: string): Boolean;
begin
  if DirectoryExists(APath) then
    Result := LoadProject(APath)
  else if LowerCase(ExtractFileExt(APath)) = '.ctxpkg' then
    Result := LoadPackage(APath)
  else if FileExists(APath) and (LowerCase(ExtractFileName(APath)) = 'project.json') then
    Result := LoadProject(ExtractFileDir(APath))
  else
    Result := LoadProject(APath);
end;

procedure TContextRunnerSession.Progress(ADeltaTime: Double);
begin
  if FEngine = nil then Exit;
  try
    FEngine.Progress(ADeltaTime);
    FEngine.Update;
    if FRuntime <> nil then
      FExecutedCalls := FRuntime.ExecutedCalls;
    Refresh;
  except
    on E: Exception do
      FLastError := E.Message;
  end;
end;

function TContextRunnerSession.ClickChoice(AIndex: Integer): Boolean;
var
  n: TContextEngineNodeBase;
begin
  Result := False;
  if (FEngine = nil) or (AIndex < 0) or (AIndex >= FEngine.InteractiveSubList.Count) then
    Exit;
  n := TContextEngineNodeBase(FEngine.InteractiveSubList[AIndex]);
  if n = nil then Exit;
  try
    FEngine.Click(n);
    FEngine.Progress(0.05);
    FEngine.Update;
    if FRuntime <> nil then
      FExecutedCalls := FRuntime.ExecutedCalls;
    SyncScriptErrors;
    Refresh;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      AppendLog(RawToStr(UTF8String('点击失败: ') + U8FromStr(E.Message)));
    end;
  end;
end;

function TContextRunnerSession.NumberClick(AIndex: Integer): Boolean;
var
  n: TNumberModule;
begin
  Result := False;
  if (AIndex < 0) or (AIndex >= FNumbers.Count) then
    Exit;
  n := TNumberModule(FNumbers[AIndex]);
  if n = nil then Exit;
  try
    n.DoClick;
    if FEngine <> nil then
    begin
      FEngine.Progress(0.05);
      FEngine.Update;
    end;
    if FRuntime <> nil then
      FExecutedCalls := FRuntime.ExecutedCalls;
    Refresh;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      AppendLog(RawToStr(UTF8String('数值操作失败: ') + U8FromStr(E.Message)));
    end;
  end;
end;

function TContextRunnerSession.SaveState(const AFile: string): Boolean;
var
  ms: TMS64;
begin
  Result := False;
  if FEngine = nil then Exit;
  try
    ms := TMS64.Create;
    try
      FEngine.SaveToStream(ms);
      ms.SaveToFile(UTF8String(AFile));
      Result := True;
    finally
      ms.Free;
    end;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      AppendLog(RawToStr(UTF8String('存档失败: ') + U8FromStr(E.Message)));
    end;
  end;
end;

function TContextRunnerSession.LoadState(const AFile: string): Boolean;
var
  ms: TMS64;
begin
  Result := False;
  if FEngine = nil then Exit;
  if not FileExists(AFile) then
  begin
    FLastError := RawToStr(UTF8String('未找到存档: ') + U8FromStr(AFile));
    Exit;
  end;
  try
    ms := TMS64.Create;
    try
      ms.LoadFromFile(UTF8String(AFile));
      ms.Position := 0;
      FEngine.LoadFromStream(ms);
      FEngine.Update;
      Refresh;
      Result := True;
    finally
      ms.Free;
    end;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      AppendLog(RawToStr(UTF8String('读档失败: ') + U8FromStr(E.Message)));
    end;
  end;
end;

function TContextRunnerSession.ChoiceCount: Integer;
begin
  if FEngine = nil then
    Result := 0
  else
    Result := FEngine.InteractiveSubList.Count;
end;

function TContextRunnerSession.ChoiceText(AIndex: Integer): string;
var
  n: TContextEngineNodeBase;
begin
  Result := '';
  if (FEngine = nil) or (AIndex < 0) or (AIndex >= FEngine.InteractiveSubList.Count) then
    Exit;
  n := TContextEngineNodeBase(FEngine.InteractiveSubList[AIndex]);
  if n <> nil then
    Result := RunnerSysToUtf8(n.Text);
end;

function TContextRunnerSession.NumberCount: Integer;
begin
  Result := FNumbers.Count;
end;

function TContextRunnerSession.NumberText(AIndex: Integer): string;
var
  n: TNumberModule;
  nm: UTF8String;
begin
  Result := '';
  if (AIndex < 0) or (AIndex >= FNumbers.Count) then Exit;
  n := TNumberModule(FNumbers[AIndex]);
  if n = nil then Exit;
  nm := U8FromSys(n.Name);
  if nm = '' then nm := U8FromSys(n.SymbolName);
  Result := RawToStr(nm + UTF8String('  =  ') + U8Var(n.CurrentValue));
end;

function TContextRunnerSession.TaskCount: Integer;
begin
  Result := FTasks.Count;
end;

function TContextRunnerSession.TaskText(AIndex: Integer): string;
var
  t: TTaskBase;
  st: UTF8String;
begin
  Result := '';
  if (AIndex < 0) or (AIndex >= FTasks.Count) then Exit;
  t := TTaskBase(FTasks[AIndex]);
  if t = nil then Exit;
  if t.IsFinished then st := UTF8String('已完成')
  else if t.IsOpened then st := UTF8String('进行中')
  else st := UTF8String('未开启');
  Result := RawToStr(U8FromSys(t.Name) + UTF8String('  [') + st + UTF8String(']'));
end;

function TContextRunnerSession.TaskDetail(AIndex: Integer): string;
var
  t: TTaskBase;
  sl: TStringList;
  i: Integer;
  st, txt: string;
begin
  Result := '';
  if (AIndex < 0) or (AIndex >= FTasks.Count) then Exit;
  t := TTaskBase(FTasks[AIndex]);
  if t = nil then Exit;
  if t.IsFinished then st := '已完成'
  else if t.IsOpened then st := '进行中'
  else st := '未开启';
  sl := TStringList.Create;
  try
    sl.Add('任务：' + RunnerSysToUtf8(t.Name));
    sl.Add('状态：' + st);
    if Trim(t.flag) <> '' then
      sl.Add('标记：' + RunnerSysToUtf8(t.flag));
    txt := Trim(RunnerSysToUtf8(t.Text));
    if txt <> '' then
    begin
      sl.Add('');
      sl.Add(txt);
    end;
    if t.Description.Count > 0 then
    begin
      sl.Add('');
      sl.Add('任务说明：');
      for i := 0 to t.Description.Count - 1 do
        if Trim(RunnerSysToUtf8(t.Description[i])) <> '' then
          sl.Add('  ' + RunnerSysToUtf8(t.Description[i]));
    end;
    txt := Trim(RunnerSysToUtf8(t.StateInformation));
    if txt <> '' then
    begin
      sl.Add('');
      sl.Add('任务进度：' + txt);
    end;
    Result := TrimRight(sl.Text);
  finally
    sl.Free;
  end;
end;

function TContextRunnerSession.ModuleAuthor: string;
begin
  if FEngine <> nil then
    Result := RunnerSysToUtf8(FEngine.Author)
  else
    Result := '';
end;

function TContextRunnerSession.ModuleWeb: string;
begin
  if FEngine <> nil then
    Result := RunnerSysToUtf8(FEngine.Web)
  else
    Result := '';
end;

function TContextRunnerSession.ModuleWelcome: string;
var
  i: Integer;
  sl: TStringList;
begin
  Result := '';
  if (FEngine = nil) or (FEngine.WelcomeInfo = nil) then Exit;
  sl := TStringList.Create;
  try
    for i := 0 to FEngine.WelcomeInfo.Count - 1 do
      sl.Add(RunnerSysToUtf8(FEngine.WelcomeInfo[i]));
    Result := TrimRight(sl.Text);
  finally
    sl.Free;
  end;
end;

function TContextRunnerSession.GetTitle: string;
begin
  if FEngine <> nil then
    Result := RunnerSysToUtf8(FEngine.Title)
  else
    Result := '';
end;

function TContextRunnerSession.HasScripts: Boolean;
begin
  Result := FRuntime <> nil;
end;

end.
