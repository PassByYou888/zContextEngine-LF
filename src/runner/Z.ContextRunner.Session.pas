{ Reusable headless game session for the generic context engine runner.

  Loads either a migrated v2 project directory (project.json + resources +
  Z.PascalScript scripts) or a compiled .ctxpkg package, drives the engine
  lifecycle, exposes current scene text / choices / numbers / tasks, and
  exposes the same feed/state/slot semantics as the legacy Delphi mobile
  runtime so several front-ends (LCL runner, CLI, MCP) can share one model. }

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
  Z.ContextEngine.ScriptHost,
  Z.ContextRunner.Combat;

const
  ContextRunnerSlotCount = 4;

type
  TContextFeedKind = (cfkText, cfkHighlight, cfkImage, cfkTask, cfkVideo, cfkRich);
  TContextFeedStyle = (cfsNormal, cfsScene, cfsHeader, cfsFooter, cfsSystem, cfsNumberInfo);

  TContextFeedItem = class
  public
    Kind: TContextFeedKind;
    Style: TContextFeedStyle;
    Text: string;
    LeftText, ClickText, RightText: string;
    TopText, ImageFile, BottomText: string;
    VideoFile: string;
    { Authored at post time: whether clicking the attached image/video opens a
      full-screen, zoomable media viewer. }
    MediaFullscreen: Boolean;
    Dynamic: Boolean;
    UserData: Variant;
    Target: TObject;
    CallbackName: string;
    KeyObj: TObject;
    Task: TTaskBase;
    constructor Create(AKind: TContextFeedKind);
    function HasClick: Boolean;
  end;

  TOpenNumberState = class
  public
    Number: TNumberModule;
    GroupName: string;
    Caption: string;
    LastValue: string;
    ChangeTimePostInfo: Boolean;
    DisplayMode: string;
    RangeMin: Double;
    RangeMax: Double;
    ImageOn: string;
    ImageOff: string;
    OnText: string;
    OffText: string;
    IsOn: Boolean;
    Ratio: Double;
  end;

  TContextClickEvent = class
  public
    Seq: Integer;
    Time: string;
    ElapsedMs: Int64;
    Kind: string;
    Source: string;
    Index: Integer;
    TargetID: string;
    LabelText: string;
    Detail: string;
    SceneBefore: string;
    TaskBefore: string;
    MenuBefore: string;
    BattleBefore: string;
    Ok: Boolean;
    SceneAfter: string;
    MenuAfter: string;
    BattleAfter: string;
  end;

  TContextRunnerSession = class
  private
    FSourceName: string;
    FIsProject: Boolean;
    FProject: TV2Project;
    FPackage: TMS64;
    FEngine: TContextInterfaceDataEngine;
    FRuntime: TContextScriptRuntime;
    FLog: TStringList;
    FFeed: TList;
    FOpenNumbers: TList;
    FSceneText: string;
    FNumbers: TCore_ListForObj;
    FTasks: TList;
    FLastError: string;
    FExecutedCalls: Integer;
    FScriptErrorCount: Integer;
    FFeedVersion: Integer;
    FVersion: Integer;
    FFeelEnvir: TContextFeelEnviroments;
    FHeaderText: string;
    FCurrentTask: TTaskBase;
    FLastSceneNode: TContextEngineInteractiveNode;
    FLastSceneIndex: Integer;
    FSaveRootDir: string;
    FModuleKey: string;
    { Rich interaction extension state }
    FProjectDir: string;
    FAudioCues: TStringList; // absolute entries: seq|kind|resolvedFileName
    FAudioSeq: Integer;
    FCurrentBgm: string;
    FOpenMenuID: string;
    FBattle: TCombatEngine;
    FBattleCallbacksDone: Boolean;
    FMenuElapsed: Double;
    FBattleTurnElapsed: Double;
    FBattleTotalElapsed: Double;
    FBattleDefaultAction: string;
    FBattleTurnSeconds: Integer;
    FBattleTotalSeconds: Integer;
    FSceneTimerNode: TV2Node;
    FSceneTimeoutSeconds: Integer;
    FSceneTimeoutRemaining: Double;
    FAutoNotice: string;
    FAutoNoticeSeq: Integer;
    FClickHistoryEnabled: Boolean;
    FClickEvents: TList;
    FClickHistoryStart: TDateTime;
    FNextClickSource: string;
    FCanvasSpecs: TStringList;
    FInFullscreenMenuClick: Boolean;
    FClosingFullscreenMenuID: string;
    FReopenBlocked: Boolean;
    FFullscreenNoticeSeq: Integer;
    function FeedPostBlocked: Boolean;
    function BeginClickEvent(const AKind, ATargetID, ALabel, ADetail: string;
      AIndex: Integer): TContextClickEvent;
    procedure FinishClickEvent(AEvent: TContextClickEvent; AOk: Boolean);
    function ClickEventToJson(AEvent: TContextClickEvent): string;
    procedure AutoSaveClickHistory;
    procedure SetAutoNotice(const AText: string);
    procedure TickTimers(ADt: Double);
    function PickBattleDefaultAction: string;
    function FindActionText(const AID: string): string;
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
    procedure PostVideo(Sender: TContextInterfaceDataEngine; TopText, VideoFileName, BottomText: SystemString;
      DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
    procedure PostBubbleMedia(Sender: TContextInterfaceDataEngine; Textinfo, MediaFileName: SystemString;
      IsVideo, Fullscreen: Boolean);
    procedure HandleExtCommand(Sender: TContextInterfaceDataEngine; const Cmd, Arg: SystemString);
    procedure HandleClear(Sender: TContextInterfaceDataEngine);
    procedure HandleClearHighlight(Sender: TContextInterfaceDataEngine);
    procedure HandleClearImage(Sender: TContextInterfaceDataEngine);
    procedure HandleUpdate(Sender: TContextInterfaceDataEngine);
    procedure HandleAllStateUpdate(Sender: TContextInterfaceDataEngine);
    procedure HandleFeelEnvir(Sender: TContextInterfaceDataEngine; E: TContextFeelEnviroments);
    procedure HandleSetHeader(Sender: TContextInterfaceDataEngine; Textinfo: SystemString);
    procedure HandleOpenNumber(Sender: TContextInterfaceDataEngine; nm: TNumberModule; ChangeTimePostInfo: Boolean);
    procedure HandleCloseNumber(Sender: TContextInterfaceDataEngine; nm: TNumberModule);
    procedure HandleTaskOpen(Sender: TContextInterfaceDataEngine; Task: TTaskBase);
    procedure HandleTaskFinish(Sender: TContextInterfaceDataEngine; Task: TTaskBase);
    procedure HandleTaskUnFinish(Sender: TContextInterfaceDataEngine; Task: TTaskBase);
    procedure HandleTaskClose(Sender: TContextInterfaceDataEngine; Task: TTaskBase);
    procedure HandleShowTask(Sender: TContextInterfaceDataEngine; Task: TTaskBase);
    procedure HandleCurrentTask(Sender: TContextInterfaceDataEngine; Task: TTaskBase);
    procedure HandleQuit(Sender: TContextInterfaceDataEngine);
    procedure AppendLog(const s: string);
    procedure RebuildLists;
    procedure RefreshScene;
    procedure Refresh;
    procedure RebuildOpenNumbers;
    function BuildRuntimeAndRun: Boolean;
    function GetTitle: string;
    function AddFeedRaw(AKind: TContextFeedKind; AStyle: TContextFeedStyle;
      const AText: string; ADynamic: Boolean; AKeyObj: TObject;
      const AUserData: Variant): TContextFeedItem;
    function AddTextFeed(const AText: string; AStyle: TContextFeedStyle): TContextFeedItem;
    procedure AddTaskCard(ATask: TTaskBase);
    procedure RemoveTaskCard(ATask: TTaskBase);
    procedure RemoveFeedKind(AKind: TContextFeedKind; AOnlyDynamic: Boolean);
    procedure ClearFeed;
    procedure PruneFeedKind(AKind: TContextFeedKind; AMaxCount: Integer);
    function FeedIndexOfKey(AKind: TContextFeedKind; AKeyObj: TObject;
      AStartIndex: Integer): Integer;
    function DefaultSaveRoot: string;
    function GetSaveRootDir: string;
    function SlotDir: string;
    function SlotPath(N: Integer): string;
    function GetCanSave: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    function LoadProject(const ADir: string): Boolean;
    function LoadPackage(const AFile: string): Boolean;
    function LoadPath(const APath: string): Boolean;
    procedure Progress(ADeltaTime: Double);
    procedure RefreshNow;
    function ClickChoice(AIndex: Integer): Boolean;
    function NumberClick(AIndex: Integer): Boolean;
    function ClickOpenNumber(AIndex: Integer): Boolean;
    function ClickFeed(AIndex: Integer): Boolean;
    function ToggleCurrentTaskCard: Boolean;
    function ShowAllDisplayTasks: Integer;
    procedure ClearScreen;
    function SaveState(const AFile: string): Boolean;
    function LoadState(const AFile: string): Boolean;
    function SaveSlot(N: Integer): Boolean;
    function LoadSlot(N: Integer): Boolean;
    function SlotExists(N: Integer): Boolean;
    function SlotInfo(N: Integer): string;

    { Click history for expert-system traces / AI context export }
    procedure SetClickHistoryEnabled(AEnabled: Boolean);
    procedure ClearClickHistory;
    function ClickHistoryCount: Integer;
    function ClickHistoryEventJson(AIndex: Integer): string;
    function ExportClickHistoryJson: string;
    function SaveClickHistory(const AFile: string): Boolean;
    function ClickHistoryAutoFile: string;
    property ClickHistoryEnabled: Boolean read FClickHistoryEnabled;

    { Script-driven NODE/Canvas button appearance & interactions }
    procedure SetButtonCanvas(const ATarget, ASpecJson: string);
    procedure ClearButtonCanvases;
    function ButtonCanvas(const ATarget: string): string;
    function ChoiceCanvas(AIndex: Integer): string;
    function MenuCanvas(AIndex: Integer): string;
    function BattleCanvas(const AActionID: string): string;
    function CanvasEvent(const ATarget, AEvent, APayload: string): Boolean;

    { Rich interaction extensions }
    function FindV2NodeByEnginePath(const APath: string): TV2Node;
    function V2NodeOfObject(Obj: TObject): TV2Node;
    procedure CueSound(const ACue: string);
    procedure CueBgm(const ACue: string);
    procedure ClickDefaultSound;
    procedure EmitNodeAttachments(N: TV2Node; ASceneEnter: Boolean);
    procedure OpenMenuByID(const AMenuID: string);
    procedure CloseMenuByID;
    function ClickMenu(AIndex: Integer): Boolean;
    function StartBattleByID(const ABattleID: string): Boolean;
    function BattleAction(const AActionID: string): Boolean;
    procedure NotifyBattleFinished;
    function MenuActive: Boolean;
    function MenuID: string;
    function MenuTitle: string;
    function MenuSubtitle: string;
    function MenuItemCount: Integer;
    function MenuItemID(AIndex: Integer): string;
    function MenuItemText(AIndex: Integer): string;
    function MenuItemDetail(AIndex: Integer): string;
    function MenuItemIcon(AIndex: Integer): string;
    function MenuItemAction(AIndex: Integer): string;
    function MenuItemSound(AIndex: Integer): string;
    function MenuItemDisabled(AIndex: Integer): Boolean;
    function MenuTimeoutSeconds: Integer;
    function MenuRemainingSeconds: Integer;
    function MenuDefaultText: string;
    function MenuCompact: Boolean;
    function MenuDisplayMode: string;
    function FullscreenActive: Boolean;
    function FullscreenKind: string;
    property FullscreenNoticeSeq: Integer read FFullscreenNoticeSeq;
    function MenuQuestionImage: string;
    function MenuQuestionVideo: string;
    function MenuQuestionSound: string;
    function BattleTurnSeconds: Integer;
    function BattleTurnRemainingSeconds: Integer;
    function BattleTotalRemainingSeconds: Integer;
    function BattleDefaultActionID: string;
    function BattleDefaultActionText: string;
    function SceneTimeoutSeconds: Integer;
    function SceneTimeoutRemainingSeconds: Integer;
    function SceneTimeoutText: string;
    property AutoNotice: string read FAutoNotice;
    property AutoNoticeSeq: Integer read FAutoNoticeSeq;
    function AudioCueCount: Integer;
    function AudioCueSeq(AIndex: Integer): Integer;
    function AudioCueKind(AIndex: Integer): string;
    function AudioCueFile(AIndex: Integer): string;
    property Project: TV2Project read FProject;
    property ProjectDir: string read FProjectDir;
    property CurrentBgm: string read FCurrentBgm;
    property AudioSeq: Integer read FAudioSeq;
    property Battle: TCombatEngine read FBattle;
    property MenuIsActive: Boolean read MenuActive;

    function ChoiceCount: Integer;
    function ChoiceColumns: Integer;
    function ChoiceText(AIndex: Integer): string;
    function ChoiceDetail(AIndex: Integer): string;
    function ChoiceVisible(AIndex: Integer): Boolean;
    function ChoiceIsPopupBack(AIndex: Integer): Boolean;
    function NumberCount: Integer;
    function NumberText(AIndex: Integer): string;
    function OpenNumberCount: Integer;
    function OpenNumberGroup(AIndex: Integer): string;
    function OpenNumberName(AIndex: Integer): string;
    function OpenNumberValue(AIndex: Integer): string;
    function OpenNumberDesc(AIndex: Integer): string;
    function OpenNumberClickable(AIndex: Integer): Boolean;
    function OpenNumberDisplay(AIndex: Integer): string;
    function OpenNumberRangeMin(AIndex: Integer): Double;
    function OpenNumberRangeMax(AIndex: Integer): Double;
    function OpenNumberRatio(AIndex: Integer): Double;
    function OpenNumberIsOn(AIndex: Integer): Boolean;
    function OpenNumberImageOn(AIndex: Integer): string;
    function OpenNumberImageOff(AIndex: Integer): string;
    function OpenNumberOnText(AIndex: Integer): string;
    function OpenNumberOffText(AIndex: Integer): string;
    function TaskCount: Integer;
    function TaskStarted(AIndex: Integer): Boolean;
    function TaskFinished(AIndex: Integer): Boolean;
    function TaskText(AIndex: Integer): string;
    function TaskDetail(AIndex: Integer): string;
    function FeedCount: Integer;
    function FeedItem(AIndex: Integer): TContextFeedItem;
    function FeedKindName(AIndex: Integer): string;
    function FeedTitle(AIndex: Integer): string;
    function FeedBody(AIndex: Integer): string;
    function FeedProgress(AIndex: Integer): Integer;
    function FeedHasClick(AIndex: Integer): Boolean;
    function FeedPlainText(AIndex: Integer): string;
    function CurrentTaskText: string;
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
    property FeedVersion: Integer read FFeedVersion;
    property Version: Integer read FVersion;
    property FeelEnvir: TContextFeelEnviroments read FFeelEnvir;
    property HeaderText: string read FHeaderText;
    property CurrentTask: TTaskBase read FCurrentTask;
    property CanSave: Boolean read GetCanSave;
    property SaveRootDir: string read GetSaveRootDir write FSaveRootDir;
    property ModuleKey: string read FModuleKey;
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

{ Turn a source UTF-8 literal into the raw UTF-8 byte string used by the
  session API.  Plain assignment to AnsiString would transcode the literal to
  the host codepage and double-encode it when JSON/UI outputs it as UTF-8. }
function U8Lit(const s: UTF8String): string;
begin
  Result := RawToStr(s);
end;

function RunnerSysToUtf8(const s: SystemString): string;
begin
  Result := RawToStr(U8FromSys(s));
end;

function RunnerVarToUtf8(const v: Variant): string;
begin
  Result := RawToStr(U8Var(v));
end;

function FNV1aHash(const s: string): Cardinal;
var
  i: Integer;
begin
  Result := 2166136261;
  for i := 1 to Length(s) do
  begin
    Result := Result xor Ord(s[i]);
    Result := Result * 16777619;
  end;
end;

function SanitizeFilePart(const s: string): string;
var
  i: Integer;
  c: Char;
begin
  Result := '';
  for i := 1 to Length(s) do
  begin
    c := s[i];
    if c in ['\', '/', ':', '*', '?', '"', '<', '>', '|'] then
      Result := Result + '_'
    else if c >= ' ' then
      Result := Result + c;
  end;
  Result := Trim(Result);
  if Result = '' then
    Result := 'game';
end;

function MakeModuleKey(const APath: string): string;
var
  base, full: string;
begin
  full := LowerCase(ExpandFileName(APath));
  base := ExtractFileName(ExcludeTrailingPathDelimiter(APath));
  base := ChangeFileExt(base, '');
  Result := SanitizeFilePart(base) + '_' + IntToHex(FNV1aHash(full), 8);
end;

procedure SplitNumberDescription(const d: string; out g, c: string);
var
  p, q, cut: Integer;
begin
  p := Pos('.', d);
  q := Pos(':', d);
  cut := 0;
  if (p > 0) and ((q = 0) or (p < q)) then cut := p
  else if q > 0 then cut := q;
  if cut > 0 then
  begin
    g := Copy(d, 1, cut - 1);
    c := Copy(d, cut + 1, MaxInt);
  end
  else
  begin
    g := '';
    c := d;
  end;
  if Trim(g) = '' then g := U8Lit('资源');
  if Trim(c) = '' then c := d;
end;

constructor TContextFeedItem.Create(AKind: TContextFeedKind);
begin
  inherited Create;
  Kind := AKind;
  Style := cfsNormal;
  MediaFullscreen := False;
  UserData := Null;
end;

function TContextFeedItem.HasClick: Boolean;
begin
  Result := CallbackName <> '';
end;

constructor TContextRunnerSession.Create;
begin
  inherited Create;
  FLog := TStringList.Create;
  FFeed := TList.Create;
  FOpenNumbers := TList.Create;
  FNumbers := TCore_ListForObj.Create;
  FTasks := TList.Create;
  FAudioCues := TStringList.Create;
  FAudioSeq := 0;
  FCurrentBgm := '';
  FOpenMenuID := '';
  FBattle := nil;
  FBattleCallbacksDone := False;
  FMenuElapsed := 0;
  FBattleTurnElapsed := 0;
  FBattleTotalElapsed := 0;
  FBattleDefaultAction := '';
  FBattleTurnSeconds := 0;
  FBattleTotalSeconds := 0;
  FSceneTimerNode := nil;
  FSceneTimeoutSeconds := 0;
  FSceneTimeoutRemaining := 0;
  FAutoNotice := '';
  FAutoNoticeSeq := 0;
  FClickHistoryEnabled := False;
  FClickEvents := TList.Create;
  FClickHistoryStart := Now;
  FNextClickSource := '';
  FCanvasSpecs := TStringList.Create;
  FProjectDir := '';
  FLastSceneIndex := -1;
  FFeelEnvir := [cfePrimaryState, cfgInteractiveButton, cfgNumberState, cfgSystemMenu];
end;

destructor TContextRunnerSession.Destroy;
begin
  ClearLoaded;
  ClearClickHistory;
  FClickEvents.Free;
  FCanvasSpecs.Free;
  FFeed.Free;
  FOpenNumbers.Free;
  DisposeObject(FNumbers);
  FTasks.Free;
  FLog.Free;
  FAudioCues.Free;
  inherited Destroy;
end;

procedure TContextRunnerSession.ClearFeed;
var
  i: Integer;
begin
  for i := 0 to FFeed.Count - 1 do
    TObject(FFeed[i]).Free;
  FFeed.Clear;
  Inc(FFeedVersion);
  Inc(FVersion);
end;

procedure TContextRunnerSession.ClearLoaded;
var
  i: Integer;
begin
  DetachEvents;
  if FCanvasSpecs <> nil then
    FCanvasSpecs.Clear;
  ClearFeed;
  for i := 0 to FOpenNumbers.Count - 1 do
    TOpenNumberState(FOpenNumbers[i]).Free;
  FOpenNumbers.Clear;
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
  FHeaderText := '';
  FCurrentTask := nil;
  FLastSceneNode := nil;
  FLastSceneIndex := -1;
  FModuleKey := '';
  FProjectDir := '';
  FAudioCues.Clear;
  FAudioSeq := 0;
  FCurrentBgm := '';
  FOpenMenuID := '';
  if FBattle <> nil then
  begin
    FBattle.Free;
    FBattle := nil;
  end;
  FBattleCallbacksDone := False;
  FMenuElapsed := 0;
  FBattleTurnElapsed := 0;
  FBattleTotalElapsed := 0;
  FBattleDefaultAction := '';
  FBattleTurnSeconds := 0;
  FBattleTotalSeconds := 0;
  FSceneTimerNode := nil;
  FSceneTimeoutSeconds := 0;
  FSceneTimeoutRemaining := 0;
  FNextClickSource := '';
  FClickHistoryEnabled := False;
  if FClickEvents <> nil then
    ClearClickHistory;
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
  FEngine.OnPostVideo := PostVideo;
  FEngine.OnPostBubbleMedia := PostBubbleMedia;
  FEngine.OnExtCommand := HandleExtCommand;
  FEngine.OnClear := HandleClear;
  FEngine.OnClearHighlightText := HandleClearHighlight;
  FEngine.OnClearImage := HandleClearImage;
  FEngine.OnUpdate := HandleUpdate;
  FEngine.OnAllStateUpdate := HandleAllStateUpdate;
  FEngine.OnUpdateFeelEnvir := HandleFeelEnvir;
  FEngine.OnSetHeader := HandleSetHeader;
  FEngine.OnOpenNumber := HandleOpenNumber;
  FEngine.OnCloseNumber := HandleCloseNumber;
  FEngine.OnTaskOpen := HandleTaskOpen;
  FEngine.OnTaskFinish := HandleTaskFinish;
  FEngine.OnTaskUnFinish := HandleTaskUnFinish;
  FEngine.OnTaskClose := HandleTaskClose;
  FEngine.OnShowTask := HandleShowTask;
  FEngine.OnCurrentTask := HandleCurrentTask;
  FEngine.OnQuit := HandleQuit;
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
  FEngine.OnPostVideo := nil;
  FEngine.OnPostBubbleMedia := nil;
  FEngine.OnExtCommand := nil;
  FEngine.OnClear := nil;
  FEngine.OnClearHighlightText := nil;
  FEngine.OnClearImage := nil;
  FEngine.OnUpdate := nil;
  FEngine.OnAllStateUpdate := nil;
  FEngine.OnUpdateFeelEnvir := nil;
  FEngine.OnSetHeader := nil;
  FEngine.OnOpenNumber := nil;
  FEngine.OnCloseNumber := nil;
  FEngine.OnTaskOpen := nil;
  FEngine.OnTaskFinish := nil;
  FEngine.OnTaskUnFinish := nil;
  FEngine.OnTaskClose := nil;
  FEngine.OnShowTask := nil;
  FEngine.OnCurrentTask := nil;
  FEngine.OnQuit := nil;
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

procedure TContextRunnerSession.PruneFeedKind(AKind: TContextFeedKind; AMaxCount: Integer);
var
  i, c, idx: Integer;
begin
  c := 0;
  for i := 0 to FFeed.Count - 1 do
    if TContextFeedItem(FFeed[i]).Kind = AKind then Inc(c);
  while c > AMaxCount do
  begin
    idx := -1;
    for i := 0 to FFeed.Count - 1 do
      if TContextFeedItem(FFeed[i]).Kind = AKind then
      begin
        idx := i;
        Break;
      end;
    if idx < 0 then Break;
    TObject(FFeed[idx]).Free;
    FFeed.Delete(idx);
    Dec(c);
  end;
end;

function TContextRunnerSession.FeedIndexOfKey(AKind: TContextFeedKind; AKeyObj: TObject;
  AStartIndex: Integer): Integer;
var
  i: Integer;
  it: TContextFeedItem;
begin
  Result := -1;
  if AKeyObj = nil then Exit;
  if AStartIndex < 0 then AStartIndex := 0;
  for i := AStartIndex to FFeed.Count - 1 do
  begin
    it := TContextFeedItem(FFeed[i]);
    if (it.Kind = AKind) and (it.KeyObj = AKeyObj) then
      Exit(i);
  end;
end;

function TContextRunnerSession.AddFeedRaw(AKind: TContextFeedKind; AStyle: TContextFeedStyle;
  const AText: string; ADynamic: Boolean; AKeyObj: TObject;
  const AUserData: Variant): TContextFeedItem;
var
  it: TContextFeedItem;
begin
  Result := nil;
  if AKind = cfkTask then
  begin
    // task cards are added only through AddTaskCard, which removes a previous
    // card for the same task first (legacy DeleteTaskInfoInInfoBox semantics).
  end;
  it := TContextFeedItem.Create(AKind);
  it.Style := AStyle;
  it.Text := AText;
  it.Dynamic := ADynamic;
  it.KeyObj := AKeyObj;
  it.UserData := AUserData;
  FFeed.Add(it);
  case AKind of
    cfkText: PruneFeedKind(cfkText, 120);
    cfkHighlight: PruneFeedKind(cfkHighlight, 60);
    cfkImage: PruneFeedKind(cfkImage, 40);
    cfkVideo: PruneFeedKind(cfkVideo, 12);
    cfkRich: PruneFeedKind(cfkRich, 60);
    cfkTask: PruneFeedKind(cfkTask, 30);
  end;
  Inc(FFeedVersion);
  Inc(FVersion);
  Result := it;
end;

function TContextRunnerSession.AddTextFeed(const AText: string; AStyle: TContextFeedStyle): TContextFeedItem;
begin
  Result := AddFeedRaw(cfkText, AStyle, AText, False, nil, Null);
end;

procedure TContextRunnerSession.AddTaskCard(ATask: TTaskBase);
var
  it: TContextFeedItem;
  i, idx: Integer;
begin
  if ATask = nil then Exit;
  for i := FFeed.Count - 1 downto 0 do
  begin
    it := TContextFeedItem(FFeed[i]);
    if (it.Kind = cfkTask) and (it.Task = ATask) then
    begin
      FFeed.Delete(i);
      it.Free;
    end;
  end;
  it := TContextFeedItem.Create(cfkTask);
  it.Task := ATask;
  it.Text := RunnerSysToUtf8(ATask.Text);
  FFeed.Add(it);
  PruneFeedKind(cfkTask, 30);
  Inc(FFeedVersion);
  Inc(FVersion);
end;

procedure TContextRunnerSession.RemoveTaskCard(ATask: TTaskBase);
var
  i: Integer;
  it: TContextFeedItem;
begin
  if ATask = nil then Exit;
  for i := FFeed.Count - 1 downto 0 do
  begin
    it := TContextFeedItem(FFeed[i]);
    if (it.Kind = cfkTask) and (it.Task = ATask) then
    begin
      FFeed.Delete(i);
      it.Free;
      Inc(FFeedVersion);
      Inc(FVersion);
    end;
  end;
end;

procedure TContextRunnerSession.RemoveFeedKind(AKind: TContextFeedKind; AOnlyDynamic: Boolean);
var
  i: Integer;
  it: TContextFeedItem;
  changed: Boolean;
begin
  changed := False;
  for i := FFeed.Count - 1 downto 0 do
  begin
    it := TContextFeedItem(FFeed[i]);
    if (it.Kind = AKind) and ((not AOnlyDynamic) or it.Dynamic) then
    begin
      FFeed.Delete(i);
      it.Free;
      changed := True;
    end;
  end;
  if changed then
  begin
    Inc(FFeedVersion);
    Inc(FVersion);
  end;
end;

procedure TContextRunnerSession.PostText(Sender: TContextInterfaceDataEngine; Textinfo: SystemString);
var
  s, fn: string;
  it: TContextFeedItem;
begin
  if FeedPostBlocked then Exit;
  s := RunnerSysToUtf8(Textinfo);
  AppendLog(s);
  if (FEngine <> nil) and (Copy(s, 1, 6) = 'image:') then
  begin
    fn := Copy(s, 7, MaxInt);
    if FEngine.ExistsResourceStream(SystemString(fn)) then
    begin
      it := AddFeedRaw(cfkImage, cfsNormal, '', False, nil, Null);
      it.ImageFile := fn;
      it.MediaFullscreen := True;
      Exit;
    end;
  end;
  if Copy(s, 1, 2) = '[*]' then
    AddTextFeed(Copy(s, 3, MaxInt), cfsHeader)
  else if (s = ':end:') or (Copy(s, 1, 5) = ':end:') then
    AddTextFeed(Copy(s, 6, MaxInt), cfsFooter)
  else
    AddTextFeed(s, cfsNormal);
end;

procedure TContextRunnerSession.PostObjectText(Sender: TContextInterfaceDataEngine; Obj: TCore_Object; Textinfo: SystemString);
var
  s: string;
  it: TContextFeedItem;
  idx: Integer;
  style: TContextFeedStyle;
begin
  if FeedPostBlocked then Exit;
  s := RunnerSysToUtf8(Textinfo);
  AppendLog(s);
  if (FEngine <> nil) and (Copy(s, 1, 6) = 'image:') then
  begin
    PostText(Sender, Textinfo);
    Exit;
  end;
  style := cfsNormal;
  if Copy(s, 1, 2) = '[*]' then
  begin
    s := Copy(s, 3, MaxInt);
    style := cfsHeader;
  end
  else if (s = ':end:') or (Copy(s, 1, 5) = ':end:') then
  begin
    s := Copy(s, 6, MaxInt);
    style := cfsFooter;
  end;
  idx := FeedIndexOfKey(cfkText, Obj, 0);
  if idx >= 0 then
  begin
    it := TContextFeedItem(FFeed[idx]);
    it.Text := s;
    it.Style := style;
    Inc(FFeedVersion);
    Inc(FVersion);
  end
  else
  begin
    it := AddFeedRaw(cfkText, style, s, False, Obj, Null);
    it.KeyObj := Obj;
  end;
end;

procedure TContextRunnerSession.PostHighlight(Sender: TContextInterfaceDataEngine; LeftTextinfo, ClickText, RightTextInfo: SystemString;
  DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
var
  it: TContextFeedItem;
  target: TObject;
  procName: string;
  left, clickS, right: string;
begin
  if FeedPostBlocked then Exit;
  left := RunnerSysToUtf8(LeftTextinfo);
  clickS := RunnerSysToUtf8(ClickText);
  right := RunnerSysToUtf8(RightTextInfo);
  AppendLog(left + clickS + right);
  target := nil;
  procName := '';
  TakePendingScriptClick(target, procName);
  it := AddFeedRaw(cfkHighlight, cfsNormal, left + clickS + right, DynamicLine, nil, UserData);
  it.LeftText := left;
  it.ClickText := clickS;
  it.RightText := right;
  it.Target := target;
  it.CallbackName := procName;
end;

procedure TContextRunnerSession.PostObjectHighlight(Sender: TContextInterfaceDataEngine; Obj: TCore_Object;
  LeftTextinfo, ClickText, RightTextInfo: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
var
  it: TContextFeedItem;
  target: TObject;
  procName: string;
  left, clickS, right: string;
  idx: Integer;
begin
  if FeedPostBlocked then Exit;
  left := RunnerSysToUtf8(LeftTextinfo);
  clickS := RunnerSysToUtf8(ClickText);
  right := RunnerSysToUtf8(RightTextInfo);
  AppendLog(left + clickS + right);
  target := nil;
  procName := '';
  TakePendingScriptClick(target, procName);
  idx := FeedIndexOfKey(cfkHighlight, Obj, 0);
  if idx >= 0 then
  begin
    it := TContextFeedItem(FFeed[idx]);
    it.LeftText := left;
    it.ClickText := clickS;
    it.RightText := right;
    it.Text := left + clickS + right;
    it.Dynamic := DynamicLine;
    it.UserData := UserData;
    it.Target := target;
    it.CallbackName := procName;
    Inc(FFeedVersion);
    Inc(FVersion);
  end
  else
  begin
    it := AddFeedRaw(cfkHighlight, cfsNormal, left + clickS + right, DynamicLine, Obj, UserData);
    it.LeftText := left;
    it.ClickText := clickS;
    it.RightText := right;
    it.Target := target;
    it.CallbackName := procName;
  end;
end;

procedure TContextRunnerSession.PostImage(Sender: TContextInterfaceDataEngine; TopText, ImageFileName, BottomText: SystemString;
  DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
var
  it: TContextFeedItem;
  target: TObject;
  procName: string;
begin
  if FeedPostBlocked then Exit;
  AppendLog(RawToStr(UTF8String('[图片] ') + U8FromSys(TopText + ImageFileName + BottomText)));
  target := nil;
  procName := '';
  TakePendingScriptClick(target, procName);
  it := AddFeedRaw(cfkImage, cfsNormal, '', DynamicLine, nil, UserData);
  it.TopText := RunnerSysToUtf8(TopText);
  it.ImageFile := RunnerSysToUtf8(ImageFileName);
  it.BottomText := RunnerSysToUtf8(BottomText);
  it.MediaFullscreen := True;
  it.Target := target;
  it.CallbackName := procName;
end;

procedure TContextRunnerSession.PostObjectImage(Sender: TContextInterfaceDataEngine; Obj: TCore_Object;
  TopText, ImageFileName, BottomText: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
var
  it: TContextFeedItem;
  target: TObject;
  procName: string;
  idx: Integer;
begin
  if FeedPostBlocked then Exit;
  AppendLog(RawToStr(UTF8String('[图片] ') + U8FromSys(TopText + ImageFileName + BottomText)));
  target := nil;
  procName := '';
  TakePendingScriptClick(target, procName);
  idx := FeedIndexOfKey(cfkImage, Obj, 0);
  if idx >= 0 then
  begin
    it := TContextFeedItem(FFeed[idx]);
    it.TopText := RunnerSysToUtf8(TopText);
    it.ImageFile := RunnerSysToUtf8(ImageFileName);
    it.BottomText := RunnerSysToUtf8(BottomText);
    it.MediaFullscreen := True;
    it.Dynamic := DynamicLine;
    it.UserData := UserData;
    it.Target := target;
    it.CallbackName := procName;
    Inc(FFeedVersion);
    Inc(FVersion);
  end
  else
  begin
    it := AddFeedRaw(cfkImage, cfsNormal, '', DynamicLine, Obj, UserData);
    it.TopText := RunnerSysToUtf8(TopText);
    it.ImageFile := RunnerSysToUtf8(ImageFileName);
    it.BottomText := RunnerSysToUtf8(BottomText);
    it.MediaFullscreen := True;
    it.Target := target;
    it.CallbackName := procName;
  end;
end;

procedure TContextRunnerSession.PostVideo(Sender: TContextInterfaceDataEngine; TopText, VideoFileName, BottomText: SystemString;
  DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
var
  it: TContextFeedItem;
  target: TObject;
  procName: string;
begin
  if FeedPostBlocked then Exit;
  AppendLog(RawToStr(UTF8String('[视频] ') + U8FromSys(TopText + VideoFileName + BottomText)));
  target := nil;
  procName := '';
  TakePendingScriptClick(target, procName);
  it := AddFeedRaw(cfkVideo, cfsNormal, '', DynamicLine, nil, UserData);
  it.TopText := RunnerSysToUtf8(TopText);
  it.VideoFile := RunnerSysToUtf8(VideoFileName);
  it.BottomText := RunnerSysToUtf8(BottomText);
  it.MediaFullscreen := True;
  it.Target := target;
  it.CallbackName := procName;
end;

procedure TContextRunnerSession.PostBubbleMedia(Sender: TContextInterfaceDataEngine;
  Textinfo, MediaFileName: SystemString; IsVideo, Fullscreen: Boolean);
var
  it: TContextFeedItem;
  txt, fn: string;
begin
  if FeedPostBlocked then Exit;
  txt := RunnerSysToUtf8(Textinfo);
  fn := RunnerSysToUtf8(MediaFileName);
  if Trim(fn) = '' then
  begin
    if Trim(txt) <> '' then AddTextFeed(txt, cfsNormal);
    Exit;
  end;
  if IsVideo then
  begin
    AppendLog(RawToStr(UTF8String('[视频气泡] ') + U8FromSys(Textinfo + MediaFileName)));
    it := AddFeedRaw(cfkVideo, cfsNormal, txt, False, nil, Null);
    it.TopText := txt;
    it.VideoFile := fn;
    it.MediaFullscreen := Fullscreen;
  end
  else
  begin
    AppendLog(RawToStr(UTF8String('[图片气泡] ') + U8FromSys(Textinfo + MediaFileName)));
    it := AddFeedRaw(cfkImage, cfsNormal, '', False, nil, Null);
    it.TopText := txt;
    it.ImageFile := fn;
    it.MediaFullscreen := Fullscreen;
  end;
end;

procedure TContextRunnerSession.HandleExtCommand(Sender: TContextInterfaceDataEngine; const Cmd, Arg: SystemString);
var
  c, a, t, rest: string;
  p: Integer;
begin
  c := LowerCase(Trim(RunnerSysToUtf8(Cmd)));
  a := RunnerSysToUtf8(Arg);
  if c = 'sound' then
    CueSound(a)
  else if c = 'bgm' then
    CueBgm(a)
  else if c = 'menu' then
  begin
    if Trim(a) = '' then
      CloseMenuByID
    else
      OpenMenuByID(a);
  end
  else if c = 'battle' then
  begin
    if Trim(a) <> '' then
      StartBattleByID(a);
  end
  else if c = 'canvas_set' then
  begin
    p := Pos(#1, a);
    if p > 0 then
      SetButtonCanvas(Copy(a, 1, p - 1), Copy(a, p + 1, MaxInt));
  end
  else if c = 'canvas_clear' then
    ClearButtonCanvases
  else if c = 'canvas_event' then
  begin
    p := Pos(#1, a);
    if p > 0 then
    begin
      t := Copy(a, 1, p - 1);
      rest := Copy(a, p + 1, MaxInt);
      p := Pos(#1, rest);
      if p > 0 then
        CanvasEvent(t, Copy(rest, 1, p - 1), Copy(rest, p + 1, MaxInt))
      else
        CanvasEvent(t, rest, '');
    end;
  end;
  Inc(FVersion);
end;

procedure TContextRunnerSession.HandleClear(Sender: TContextInterfaceDataEngine);
begin
  ClearFeed;
end;

procedure TContextRunnerSession.HandleClearHighlight(Sender: TContextInterfaceDataEngine);
begin
  RemoveFeedKind(cfkHighlight, False);
end;

procedure TContextRunnerSession.HandleClearImage(Sender: TContextInterfaceDataEngine);
begin
  RemoveFeedKind(cfkImage, False);
end;

procedure TContextRunnerSession.HandleUpdate(Sender: TContextInterfaceDataEngine);
begin
  Inc(FVersion);
end;

procedure TContextRunnerSession.HandleAllStateUpdate(Sender: TContextInterfaceDataEngine);
begin
  Inc(FVersion);
end;

procedure TContextRunnerSession.HandleFeelEnvir(Sender: TContextInterfaceDataEngine; E: TContextFeelEnviroments);
begin
  FFeelEnvir := E;
  Inc(FVersion);
end;

procedure TContextRunnerSession.HandleSetHeader(Sender: TContextInterfaceDataEngine; Textinfo: SystemString);
begin
  FHeaderText := RunnerSysToUtf8(Textinfo);
  Inc(FVersion);
end;

procedure TContextRunnerSession.HandleOpenNumber(Sender: TContextInterfaceDataEngine; nm: TNumberModule; ChangeTimePostInfo: Boolean);
begin
  // RebuildOpenNumbers reads engine state on the next Refresh; only make sure
  // the UI notices immediately when this happens inside a script callback.
  Inc(FVersion);
end;

procedure TContextRunnerSession.HandleCloseNumber(Sender: TContextInterfaceDataEngine; nm: TNumberModule);
begin
  Inc(FVersion);
end;

procedure TContextRunnerSession.HandleTaskOpen(Sender: TContextInterfaceDataEngine; Task: TTaskBase);
begin
  if (FEngine <> nil) and FEngine.TaskOpenInfo and (Task <> nil) then
    AddTaskCard(Task);
end;

procedure TContextRunnerSession.HandleTaskFinish(Sender: TContextInterfaceDataEngine; Task: TTaskBase);
var
  s: string;
begin
  if Task = nil then Exit;
  RemoveTaskCard(Task);
  if (FEngine <> nil) and FEngine.TaskFinishInfo and (not Task.Silence) and Task.Visible then
  begin
    s := RawToStr(UTF8String('完成任务 ') + U8FromSys(Task.Text) + #13#10 + U8FromSys(Task.Description.Text));
    AppendLog(s);
    AddTextFeed(s, cfsSystem);
  end;
end;

procedure TContextRunnerSession.HandleTaskUnFinish(Sender: TContextInterfaceDataEngine; Task: TTaskBase);
begin
  // Legacy runtime leaves unfinished-state display untouched.
end;

procedure TContextRunnerSession.HandleTaskClose(Sender: TContextInterfaceDataEngine; Task: TTaskBase);
begin
  RemoveTaskCard(Task);
end;

procedure TContextRunnerSession.HandleShowTask(Sender: TContextInterfaceDataEngine; Task: TTaskBase);
begin
  AddTaskCard(Task);
end;

procedure TContextRunnerSession.HandleCurrentTask(Sender: TContextInterfaceDataEngine; Task: TTaskBase);
begin
  FCurrentTask := Task;
  Inc(FVersion);
end;

procedure TContextRunnerSession.HandleQuit(Sender: TContextInterfaceDataEngine);
begin
  AppendLog(U8Lit('引擎请求退出'));
end;

{ ===================== rich interaction extensions ===================== }

function TContextRunnerSession.FindV2NodeByEnginePath(const APath: string): TV2Node;
var
  s, part: string;
  p, id, i: Integer;
  cur, child: TV2Node;
  firstFound: Boolean;
begin
  Result := nil;
  if (FProject = nil) or (FProject.Root = nil) then Exit;
  s := Trim(APath);
  if s = '' then Exit;
  cur := FProject.Root;
  firstFound := False;
  while s <> '' do
  begin
    p := Pos(':', s);
    if p > 0 then
    begin
      part := Copy(s, 1, p - 1);
      s := Copy(s, p + 1, MaxInt);
    end
    else
    begin
      part := s;
      s := '';
    end;
    id := StrToIntDef(Trim(part), -999999);
    if not firstFound then
    begin
      if id <> cur.ID then Exit;
      firstFound := True;
    end
    else
    begin
      child := nil;
      for i := 0 to cur.Children.Count - 1 do
        if TV2Node(cur.Children[i]).ID = id then
        begin
          child := TV2Node(cur.Children[i]);
          Break;
        end;
      if child = nil then Exit;
      cur := child;
    end;
  end;
  if firstFound then
    Result := cur;
end;

function TContextRunnerSession.V2NodeOfObject(Obj: TObject): TV2Node;
begin
  Result := nil;
  if (Obj is TContextEngineNodeBase) then
    Result := FindV2NodeByEnginePath(RunnerSysToUtf8(TContextEngineNodeBase(Obj).Path));
end;

function TContextRunnerSession.AudioCueCount: Integer;
begin
  Result := FAudioCues.Count;
end;

function TContextRunnerSession.AudioCueSeq(AIndex: Integer): Integer;
var
  line: string;
  p: Integer;
begin
  Result := 0;
  if (AIndex < 0) or (AIndex >= FAudioCues.Count) then Exit;
  line := FAudioCues[AIndex];
  p := Pos('|', line);
  if p > 0 then
    Result := StrToIntDef(Copy(line, 1, p - 1), 0);
end;

function TContextRunnerSession.AudioCueKind(AIndex: Integer): string;
var
  line, rest: string;
  p: Integer;
begin
  Result := '';
  if (AIndex < 0) or (AIndex >= FAudioCues.Count) then Exit;
  line := FAudioCues[AIndex];
  p := Pos('|', line);
  if p = 0 then Exit;
  rest := Copy(line, p + 1, MaxInt);
  p := Pos('|', rest);
  if p > 0 then
    Result := Copy(rest, 1, p - 1)
  else
    Result := rest;
end;

function TContextRunnerSession.AudioCueFile(AIndex: Integer): string;
var
  line, rest: string;
  p: Integer;
begin
  Result := '';
  if (AIndex < 0) or (AIndex >= FAudioCues.Count) then Exit;
  line := FAudioCues[AIndex];
  p := Pos('|', line);
  if p = 0 then Exit;
  rest := Copy(line, p + 1, MaxInt);
  p := Pos('|', rest);
  if p > 0 then
    Result := Copy(rest, p + 1, MaxInt);
end;

procedure TContextRunnerSession.CueSound(const ACue: string);
var
  resolved: string;
begin
  if Trim(ACue) = '' then Exit;
  resolved := ACue;
  if FProject <> nil then
    resolved := RawToStr(FProject.Audio.Resolve(U8FromStr(ACue)));
  if Trim(resolved) = '' then resolved := ACue;
  Inc(FAudioSeq);
  FAudioCues.Add(IntToStr(FAudioSeq) + '|sound|' + resolved);
  Inc(FVersion);
end;

procedure TContextRunnerSession.CueBgm(const ACue: string);
var
  resolved: string;
begin
  if ACue = '' then
  begin
    FCurrentBgm := '';
    Inc(FAudioSeq);
    FAudioCues.Add(IntToStr(FAudioSeq) + '|bgm|');
    Inc(FVersion);
    Exit;
  end;
  resolved := ACue;
  if FProject <> nil then
    resolved := RawToStr(FProject.Audio.Resolve(U8FromStr(ACue)));
  if Trim(resolved) = '' then resolved := ACue;
  FCurrentBgm := resolved;
  Inc(FAudioSeq);
  FAudioCues.Add(IntToStr(FAudioSeq) + '|bgm|' + resolved);
  Inc(FVersion);
end;

procedure TContextRunnerSession.ClickDefaultSound;
begin
  if (FProject <> nil) and (FProject.Audio.Click <> '') then
    CueSound(RawToStr(FProject.Audio.Click));
end;

procedure TContextRunnerSession.EmitNodeAttachments(N: TV2Node; ASceneEnter: Boolean);
var
  i: Integer;
  it: TContextFeedItem;
  fn: string;
begin
  if (N = nil) or (FProject = nil) then Exit;
  if N.Bgm <> '' then
    CueBgm(RawToStr(N.Bgm));
  if N.Sound <> '' then
    CueSound(RawToStr(N.Sound));
  for i := 0 to N.Images.Count - 1 do
  begin
    fn := string(N.Images[i]);
    it := AddFeedRaw(cfkImage, cfsNormal, '', False, nil, Null);
    it.ImageFile := fn;
    it.MediaFullscreen := True;
    AppendLog(U8Lit('[图片] ') + fn);
  end;
  for i := 0 to N.Videos.Count - 1 do
  begin
    fn := string(N.Videos[i]);
    it := AddFeedRaw(cfkVideo, cfsNormal, '', False, nil, Null);
    it.VideoFile := fn;
    it.MediaFullscreen := True;
    AppendLog(U8Lit('[视频] ') + fn);
  end;
  if N.Menu <> '' then
    OpenMenuByID(RawToStr(N.Menu));
  if (N.Battle <> '') and ((FBattle = nil) or (not FBattle.Active)) then
    StartBattleByID(RawToStr(N.Battle));
  if ASceneEnter and (N.Bgm = '') and (FCurrentBgm = '') and (FProject.Audio.Bgm <> '') then
    CueBgm(RawToStr(FProject.Audio.Bgm));
end;

procedure TContextRunnerSession.OpenMenuByID(const AMenuID: string);
var
  m: TV2MenuDef;
  id: string;
begin
  id := Trim(AMenuID);
  if FProject = nil then Exit;
  if FInFullscreenMenuClick and SameText(id, FClosingFullscreenMenuID) then
  begin
    FReopenBlocked := True;
    AppendLog(U8Lit('[全屏模板] 点击后必须关闭，已拦截脚本重新打开同一模板'));
    Exit;
  end;
  m := FProject.FindMenu(U8FromStr(id));
  if m = nil then
  begin
    FLastError := RawToStr(UTF8String('未找到子菜单: ') + U8FromStr(id));
    Exit;
  end;
  FOpenMenuID := id;
  FMenuElapsed := 0;
  FLastError := '';
  AppendLog(RawToStr(UTF8String('[子菜单] ') + m.Title));
  if m.QuestionSound <> '' then
    CueSound(RawToStr(m.QuestionSound));
  Inc(FVersion);
end;

procedure TContextRunnerSession.CloseMenuByID;
begin
  if FOpenMenuID <> '' then
  begin
    FOpenMenuID := '';
    Inc(FVersion);
  end;
end;

function TContextRunnerSession.MenuActive: Boolean;
begin
  Result := (FOpenMenuID <> '') and (FProject <> nil) and (FProject.FindMenu(U8FromStr(FOpenMenuID)) <> nil);
end;

function TContextRunnerSession.MenuID: string;
begin
  if MenuActive then Result := FOpenMenuID else Result := '';
end;

function TContextRunnerSession.MenuTitle: string;
var m: TV2MenuDef;
begin
  Result := '';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if m <> nil then Result := RawToStr(m.Title);
end;

function TContextRunnerSession.MenuSubtitle: string;
var m: TV2MenuDef;
begin
  Result := '';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if m <> nil then Result := RawToStr(m.Subtitle);
end;

function TContextRunnerSession.MenuItemCount: Integer;
var m: TV2MenuDef;
begin
  Result := 0;
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if m <> nil then Result := m.Items.Count;
end;

function TContextRunnerSession.MenuItemID(AIndex: Integer): string;
var m: TV2MenuDef; it: TV2MenuItem;
begin
  Result := '';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if (m = nil) or (AIndex < 0) or (AIndex >= m.Items.Count) then Exit;
  it := TV2MenuItem(m.Items[AIndex]);
  Result := RawToStr(it.ID);
end;

function TContextRunnerSession.MenuItemText(AIndex: Integer): string;
var m: TV2MenuDef; it: TV2MenuItem;
begin
  Result := '';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if (m = nil) or (AIndex < 0) or (AIndex >= m.Items.Count) then Exit;
  it := TV2MenuItem(m.Items[AIndex]);
  Result := RawToStr(it.Text);
end;

function TContextRunnerSession.MenuItemDetail(AIndex: Integer): string;
var m: TV2MenuDef; it: TV2MenuItem;
begin
  Result := '';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if (m = nil) or (AIndex < 0) or (AIndex >= m.Items.Count) then Exit;
  it := TV2MenuItem(m.Items[AIndex]);
  Result := RawToStr(it.Detail);
end;

function TContextRunnerSession.MenuItemIcon(AIndex: Integer): string;
var m: TV2MenuDef; it: TV2MenuItem;
begin
  Result := '';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if (m = nil) or (AIndex < 0) or (AIndex >= m.Items.Count) then Exit;
  it := TV2MenuItem(m.Items[AIndex]);
  Result := RawToStr(it.Icon);
end;

function TContextRunnerSession.MenuItemAction(AIndex: Integer): string;
var m: TV2MenuDef; it: TV2MenuItem;
begin
  Result := '';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if (m = nil) or (AIndex < 0) or (AIndex >= m.Items.Count) then Exit;
  it := TV2MenuItem(m.Items[AIndex]);
  Result := LowerCase(RawToStr(it.Action));
  if Result = '' then Result := 'callback';
end;

function TContextRunnerSession.MenuItemSound(AIndex: Integer): string;
var m: TV2MenuDef; it: TV2MenuItem;
begin
  Result := '';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if (m = nil) or (AIndex < 0) or (AIndex >= m.Items.Count) then Exit;
  it := TV2MenuItem(m.Items[AIndex]);
  Result := RawToStr(it.Sound);
end;

function TContextRunnerSession.MenuItemDisabled(AIndex: Integer): Boolean;
var m: TV2MenuDef; it: TV2MenuItem;
begin
  Result := True;
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if (m = nil) or (AIndex < 0) or (AIndex >= m.Items.Count) then Exit;
  it := TV2MenuItem(m.Items[AIndex]);
  Result := it.Disabled;
end;

function TContextRunnerSession.MenuTimeoutSeconds: Integer;
var m: TV2MenuDef;
begin
  Result := 0;
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if m <> nil then Result := m.TimeoutSeconds;
end;

function TContextRunnerSession.MenuRemainingSeconds: Integer;
var
  r: Double;
begin
  if not MenuActive then Exit(0);
  if MenuTimeoutSeconds <= 0 then Exit(0);
  r := MenuTimeoutSeconds - FMenuElapsed;
  if r < 0 then r := 0;
  Result := Trunc(r) + Ord(Frac(r) > 0);
end;

function TContextRunnerSession.MenuDefaultText: string;
var
  m: TV2MenuDef;
  i: Integer;
  it: TV2MenuItem;
begin
  Result := '';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if m = nil then Exit;
  for i := 0 to m.Items.Count - 1 do
  begin
    it := TV2MenuItem(m.Items[i]);
    if SameText(RawToStr(it.ID), RawToStr(m.DefaultID)) then
      Exit(RawToStr(it.Text));
  end;
end;

function TContextRunnerSession.MenuCompact: Boolean;
var m: TV2MenuDef;
begin
  Result := False;
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if m <> nil then Result := m.Compact;
end;

function TContextRunnerSession.MenuDisplayMode: string;
var m: TV2MenuDef;
begin
  Result := 'half';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if m = nil then Exit;
  if LowerCase(Trim(RawToStr(m.DisplayMode))) = 'full' then Result := 'full';
end;

function TContextRunnerSession.FullscreenActive: Boolean;
begin
  Result := False;
  if MenuActive and (MenuDisplayMode = 'full') then Exit(True);
  if (FBattle <> nil) and FBattle.Active and (not FBattle.Finished) then Exit(True);
end;

function TContextRunnerSession.FullscreenKind: string;
begin
  Result := '';
  if MenuActive and (MenuDisplayMode = 'full') then Exit('menu');
  if (FBattle <> nil) and FBattle.Active and (not FBattle.Finished) then Exit('battle');
end;

function TContextRunnerSession.FeedPostBlocked: Boolean;
begin
  Result := False;
  if not FullscreenActive then Exit;
  FLastError := U8Lit('全屏模式下不能发送滚动信息');
  Inc(FFullscreenNoticeSeq);
  Inc(FVersion);
  AppendLog(RawToStr(UTF8String('[全屏模式] ') + U8Lit('全屏模式下不能发送滚动信息')));
  Result := True;
end;

function TContextRunnerSession.MenuQuestionImage: string;
var m: TV2MenuDef;
begin
  Result := '';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if m <> nil then Result := RawToStr(m.QuestionImage);
end;

function TContextRunnerSession.MenuQuestionVideo: string;
var m: TV2MenuDef;
begin
  Result := '';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if m <> nil then Result := RawToStr(m.QuestionVideo);
end;

function TContextRunnerSession.MenuQuestionSound: string;
var m: TV2MenuDef;
begin
  Result := '';
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if m <> nil then Result := RawToStr(m.QuestionSound);
end;

function TContextRunnerSession.BattleTurnSeconds: Integer;
begin
  Result := FBattleTurnSeconds;
end;

function TContextRunnerSession.BattleTurnRemainingSeconds: Integer;
var r: Double;
begin
  if (FBattle = nil) or FBattle.Finished or (FBattleTurnSeconds <= 0) then Exit(0);
  r := FBattleTurnSeconds - FBattleTurnElapsed;
  if r < 0 then r := 0;
  Result := Trunc(r) + Ord(Frac(r) > 0);
end;

function TContextRunnerSession.BattleTotalRemainingSeconds: Integer;
var r: Double;
begin
  if (FBattle = nil) or (FBattleTotalSeconds <= 0) then Exit(0);
  r := FBattleTotalSeconds - FBattleTotalElapsed;
  if r < 0 then r := 0;
  Result := Trunc(r) + Ord(Frac(r) > 0);
end;

function TContextRunnerSession.BattleDefaultActionID: string;
begin
  Result := '';
  if FBattle = nil then Exit;
  Result := PickBattleDefaultAction;
end;

function TContextRunnerSession.BattleDefaultActionText: string;
var id: string;
begin
  Result := '';
  id := BattleDefaultActionID;
  if id <> '' then Result := FindActionText(id);
end;

function TContextRunnerSession.SceneTimeoutSeconds: Integer;
begin
  Result := FSceneTimeoutSeconds;
end;

function TContextRunnerSession.SceneTimeoutRemainingSeconds: Integer;
var r: Double;
begin
  if FSceneTimeoutSeconds <= 0 then Exit(0);
  r := FSceneTimeoutRemaining;
  if r < 0 then r := 0;
  Result := Trunc(r) + Ord(Frac(r) > 0);
end;

function TContextRunnerSession.SceneTimeoutText: string;
begin
  Result := '';
  if FSceneTimerNode <> nil then Result := RawToStr(FSceneTimerNode.TimeoutText);
end;

function TContextRunnerSession.ClickMenu(AIndex: Integer): Boolean;
var
  m: TV2MenuDef;
  it: TV2MenuItem;
  act, procName, cbid: string;
  v, ud: Variant;
  ran: Boolean;
  ev: TContextClickEvent;
  menuKey, itemKey, itemText, itemDetail: string;
  noticeBefore: Integer;
begin
  Result := False;
  if not MenuActive then Exit;
  m := FProject.FindMenu(U8FromStr(FOpenMenuID));
  if (m = nil) or (AIndex < 0) or (AIndex >= m.Items.Count) then Exit;
  it := TV2MenuItem(m.Items[AIndex]);
  if it.Disabled then Exit;
  menuKey := RawToStr(m.ID);
  itemKey := RawToStr(it.ID);
  itemText := RawToStr(it.Text);
  itemDetail := RawToStr(it.Detail);
  ev := BeginClickEvent('menu', menuKey + '/' + itemKey, itemText, itemDetail, AIndex);
  ClickDefaultSound;
  if it.Sound <> '' then
    CueSound(RawToStr(it.Sound));
  act := LowerCase(RawToStr(it.Action));
  if act = '' then act := 'callback';
  FInFullscreenMenuClick := LowerCase(Trim(RawToStr(m.DisplayMode))) = 'full';
  FClosingFullscreenMenuID := menuKey;
  FReopenBlocked := False;
  noticeBefore := FFullscreenNoticeSeq;
  FOpenMenuID := '';
  Inc(FVersion);
  try
    if act = 'callback' then
    begin
      procName := RawToStr(it.Callback);
      if procName = '' then procName := 'OnMenuSelect';
      cbid := RawToStr(it.Value);
      if cbid = '' then cbid := RawToStr(it.ID);
      ud := cbid;
      ran := False;
      if (FRuntime <> nil) and (FEngine <> nil) and (FEngine.Interactive <> nil) then
        ran := FRuntime.RunEventForCallback(FEngine.Interactive, procName, [ud], v);
      if ran then
      begin
        if FFullscreenNoticeSeq = noticeBefore then
          FLastError := '';
      end
      else
        FLastError := RawToStr(UTF8String('未找到子菜单回调: ') + U8FromStr(procName));
      Result := ran;
    end
    else if act = 'jump' then
    begin
      if FEngine <> nil then
        FEngine.NodeJump(SystemString(RawToStr(it.Jump)));
      Result := True;
    end
    else if act = 'menu' then
    begin
      OpenMenuByID(RawToStr(it.MenuID));
      Result := MenuActive;
    end
    else if act = 'battle' then
    begin
      Result := StartBattleByID(RawToStr(it.BattleID));
    end
    else if act = 'close' then
    begin
      Result := True;
    end
    else if act = 'sound' then
    begin
      CueSound(RawToStr(it.Sound));
      Result := True;
    end
    else
    begin
      FLastError := RawToStr(UTF8String('未知子菜单动作: ') + U8FromStr(act));
    end;

    if FEngine <> nil then
    begin
      FEngine.Progress(0.05);
      FEngine.Update;
    end;
    if FRuntime <> nil then
      FExecutedCalls := FRuntime.ExecutedCalls;
    SyncScriptErrors;
    if FReopenBlocked then
      FLastError := U8Lit('全屏模板点击后必须关闭，不能重新打开同一模板');
    Refresh;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      AppendLog(RawToStr(UTF8String('子菜单处理失败: ') + U8FromStr(E.Message)));
    end;
  end;
  FInFullscreenMenuClick := False;
  FClosingFullscreenMenuID := '';
  FReopenBlocked := False;
  FinishClickEvent(ev, Result);
end;

function TContextRunnerSession.StartBattleByID(const ABattleID: string): Boolean;
var
  b: TV2BattleDef;
  id: string;
begin
  Result := False;
  if (FProject = nil) then Exit;
  id := Trim(ABattleID);
  b := FProject.FindBattle(U8FromStr(id));
  if b = nil then
  begin
    FLastError := RawToStr(UTF8String('未找到战斗配置: ') + U8FromStr(id));
    Exit;
  end;
  if FBattle <> nil then
  begin
    FBattle.Free;
    FBattle := nil;
  end;
  FBattle := TCombatEngine.Create;
  FBattle.ID := RawToStr(b.ID);
  FBattle.Title := RawToStr(b.Title);
  FBattle.ModeKey := RawToStr(b.Mode);
  FBattle.Description := RawToStr(b.Description);
  FBattle.Intro := RawToStr(b.Intro);
  FBattle.SeedValue := b.Seed;
  FBattle.MaxRounds := b.MaxRounds;
  FBattle.AllowFlee := b.AllowFlee;
  FBattle.WinCallback := RawToStr(b.WinCallback);
  FBattle.LoseCallback := RawToStr(b.LoseCallback);
  FBattle.FleeCallback := RawToStr(b.FleeCallback);
  FBattle.WinText := RawToStr(b.WinText);
  FBattle.LoseText := RawToStr(b.LoseText);
  FBattle.FleeText := RawToStr(b.FleeText);
  if FBattle.WinCallback = '' then FBattle.WinCallback := 'OnBattleWin';
  if FBattle.LoseCallback = '' then FBattle.LoseCallback := 'OnBattleLose';
  if FBattle.FleeCallback = '' then FBattle.FleeCallback := 'OnBattleFlee';

  FBattle.Player.Name := RawToStr(b.Player.Name);
  FBattle.Player.Title := RawToStr(b.Player.Title);
  FBattle.Player.Icon := RawToStr(b.Player.Icon);
  FBattle.Player.MaxHp := b.Player.HP;
  FBattle.Player.Hp := b.Player.HP;
  FBattle.Player.MaxQi := b.Player.Qi;
  FBattle.Player.Qi := b.Player.Qi;
  FBattle.Player.Atk := b.Player.Atk;
  FBattle.Player.Def := b.Player.Def;
  FBattle.Player.Speed := b.Player.Speed;
  FBattle.Player.Crit := b.Player.Crit;

  FBattle.Enemy.Name := RawToStr(b.Enemy.Name);
  FBattle.Enemy.Title := RawToStr(b.Enemy.Title);
  FBattle.Enemy.Icon := RawToStr(b.Enemy.Icon);
  FBattle.Enemy.MaxHp := b.Enemy.HP;
  FBattle.Enemy.Hp := b.Enemy.HP;
  FBattle.Enemy.MaxQi := b.Enemy.Qi;
  FBattle.Enemy.Qi := b.Enemy.Qi;
  FBattle.Enemy.Atk := b.Enemy.Atk;
  FBattle.Enemy.Def := b.Enemy.Def;
  FBattle.Enemy.Speed := b.Enemy.Speed;
  FBattle.Enemy.Crit := b.Enemy.Crit;

  FBattleCallbacksDone := False;
  FOpenMenuID := '';
  FBattleTurnElapsed := 0;
  FBattleTotalElapsed := 0;
  FBattleTurnSeconds := b.TurnSeconds;
  FBattleTotalSeconds := b.TotalSeconds;
  FBattleDefaultAction := LowerCase(RawToStr(b.DefaultAction));
  if FBattleDefaultAction = '' then
  begin
    if SameText(RawToStr(b.Mode), 'tactical') then FBattleDefaultAction := 'block'
    else if SameText(RawToStr(b.Mode), 'quick') then FBattleDefaultAction := 'steady'
    else FBattleDefaultAction := 'attack';
  end;
  FBattle.Start;
  FLastError := '';
  AppendLog(RawToStr(UTF8String('[战斗] ')) + RawToStr(b.Title) + U8Lit(' · ') + RawToStr(b.Mode));
  Inc(FVersion);
  Result := True;
end;

function TContextRunnerSession.BattleAction(const AActionID: string): Boolean;
var
  act, cue: string;
  ev: TContextClickEvent;
  battleID, battleTitle, actText, actDetail: string;
begin
  Result := False;
  if FBattle = nil then Exit;
  act := LowerCase(Trim(AActionID));
  if act = '' then Exit;
  // 模板退出按钮：允许玩家在战斗进行中主动离场，按“自动收场”结算触发回调。
  if act = 'exit' then
  begin
    if not FBattle.Finished then
      FBattle.ForceTimeoutFinish;
    if not FBattleCallbacksDone then
      NotifyBattleFinished;
    if FEngine <> nil then
    begin
      FEngine.Progress(0.05);
      FEngine.Update;
    end;
    act := 'close';
  end;
  battleID := FBattle.ID;
  battleTitle := FBattle.Title;
  actText := FindActionText(act);
  if actText = '' then
  begin
    if act = 'close' then actText := U8Lit('退出战斗')
    else actText := act;
  end;
  actDetail := battleTitle + U8Lit(' · 第 ') + IntToStr(FBattle.Round) + U8Lit(' 回合');
  ev := BeginClickEvent('battle', battleID + '/' + act, actText, actDetail, -1);
  ClickDefaultSound;
  try
    if not FBattle.DoAction(act) then
    begin
      FLastError := RawToStr(UTF8String('战斗动作无效: ') + U8FromStr(act));
      FinishClickEvent(ev, False);
      Exit;
    end;
    FLastError := '';
    FBattleTurnElapsed := 0;
    // optional dictionary sound cue for battle actions
    if (FProject <> nil) and (act <> 'close') then
    begin
      if (act = 'attack') or (act = 'break') or (act = 'rush') or (act = 'bold') or (act = 'desperate') then
        cue := 'sword'
      else if (act = 'guard') or (act = 'block') or (act = 'steady') then
        cue := 'guard'
      else if (act = 'heal') or (act = 'rest') then
        cue := 'heal'
      else if act = 'skill' then
        cue := 'skill'
      else
        cue := '';
      if (cue <> '') and (RawToStr(FProject.Audio.Resolve(U8FromStr(cue))) <> cue) then
        CueSound(RawToStr(FProject.Audio.Resolve(U8FromStr(cue))));
    end;
    if FBattle.Finished and (not FBattleCallbacksDone) then
    begin
      NotifyBattleFinished;
      if FEngine <> nil then
      begin
        FEngine.Progress(0.05);
        FEngine.Update;
      end;
    end;
    if (not FBattle.Active) then
    begin
      FBattle.Free;
      FBattle := nil;
      FBattleCallbacksDone := False;
    end;
    if FRuntime <> nil then
      FExecutedCalls := FRuntime.ExecutedCalls;
    SyncScriptErrors;
    Refresh;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      AppendLog(RawToStr(UTF8String('战斗处理失败: ') + U8FromStr(E.Message)));
    end;
  end;
  FinishClickEvent(ev, Result);
end;

procedure TContextRunnerSession.NotifyBattleFinished;
var
  def: TV2BattleDef;
  procName: string;
  v: Variant;
  ran: Boolean;
begin
  if (FBattle = nil) or (not FBattle.Finished) then Exit;
  procName := '';
  def := nil;
  if FProject <> nil then
    def := FProject.FindBattle(U8FromStr(FBattle.ID));
  case FBattle.Outcome of
    crWin: if FBattle.WinCallback <> '' then procName := FBattle.WinCallback;
    crLose: if FBattle.LoseCallback <> '' then procName := FBattle.LoseCallback;
    crFlee: if FBattle.FleeCallback <> '' then procName := FBattle.FleeCallback;
  end;
  if procName = '' then
  begin
    case FBattle.Outcome of
      crWin: procName := 'OnBattleWin';
      crLose: procName := 'OnBattleLose';
      crFlee: procName := 'OnBattleFlee';
    end;
  end;
  ran := False;
  v := FBattle.ID;
  if (FRuntime <> nil) and (FEngine <> nil) and (FEngine.Interactive <> nil) then
    ran := FRuntime.RunEventForCallback(FEngine.Interactive, procName, [v], v);
  if not ran then
    AppendLog(RawToStr(UTF8String('未找到战斗回调: ') + U8FromStr(procName)));
  FBattleCallbacksDone := True;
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
var
  node: TContextEngineInteractiveNode;
  idx: Integer;
  text, title: string;
  v2n: TV2Node;
  hasRich: Boolean;
  lines, styles, icons: TStringList;
  i: Integer;
  st, nextSt, ic, nextIc: string;

  function StyleAt(AIdx: Integer): string;
  begin
    if (AIdx >= 0) and (AIdx < styles.Count) then Result := LowerCase(Trim(styles[AIdx]))
    else Result := '';
  end;

  function IconAt(AIdx: Integer): string;
  begin
    if (AIdx >= 0) and (AIdx < icons.Count) then Result := Trim(icons[AIdx])
    else Result := '';
  end;

  procedure AddRichCard(const ATop, ABottom, AIcon: string);
  var
    it: TContextFeedItem;
  begin
    if (Trim(ATop) = '') and (Trim(ABottom) = '') and (Trim(AIcon) = '') then Exit;
    it := AddFeedRaw(cfkRich, cfsNormal, ATop, False, nil, Null);
    if it = nil then Exit;
    it.TopText := ATop;
    it.BottomText := ABottom;
    it.ImageFile := AIcon;
    it.MediaFullscreen := Trim(AIcon) <> '';
    if Trim(AIcon) <> '' then it.LeftText := 'left' else it.LeftText := 'top';
  end;
begin
  if FEngine <> nil then
    FSceneText := RunnerSysToUtf8(FEngine.InteractiveText)
  else
    FSceneText := '';

  if FEngine = nil then Exit;
  node := FEngine.Interactive;
  if node = nil then
  begin
    FLastSceneNode := nil;
    FLastSceneIndex := -1;
    Exit;
  end;
  idx := node.ActiveOriginTextIndex;
  if (node <> FLastSceneNode) or (idx <> FLastSceneIndex) then
  begin
    FLastSceneNode := node;
    FLastSceneIndex := idx;
    if node <> nil then
    begin
      FSceneTimerNode := V2NodeOfObject(node);
      if FSceneTimerNode <> nil then
      begin
        FSceneTimeoutSeconds := FSceneTimerNode.TimeoutSeconds;
        FSceneTimeoutRemaining := FSceneTimeoutSeconds;
      end
      else
      begin
        FSceneTimeoutSeconds := 0;
        FSceneTimeoutRemaining := 0;
      end;
    end;
    text := RunnerSysToUtf8(FEngine.InteractiveText);
    v2n := V2NodeOfObject(node);
    hasRich := False;
    styles := TStringList.Create;
    icons := TStringList.Create;
    try
      if v2n <> nil then
      begin
        styles.Assign(v2n.OriginTextStyles);
        icons.Assign(v2n.OriginTextIcons);
        for i := 0 to styles.Count - 1 do
          if Trim(styles[i]) <> '' then hasRich := True;
        for i := 0 to icons.Count - 1 do
          if Trim(icons[i]) <> '' then hasRich := True;
      end;

      if Trim(text) <> '' then
      begin
        if node.VisibledTitleText then
        begin
          title := Trim(RunnerSysToUtf8(node.Text));
          if title <> '' then
            AddTextFeed(title, cfsHeader);
        end;
        if hasRich then
        begin
          lines := TStringList.Create;
          try
            lines.Text := text;
            i := 0;
            while i < lines.Count do
            begin
              if Trim(lines[i]) = '' then
              begin
                Inc(i);
                Continue;
              end;
              st := StyleAt(i);
              ic := IconAt(i);
              nextSt := '';
              nextIc := '';
              if i + 1 < lines.Count then
              begin
                nextSt := StyleAt(i + 1);
                nextIc := IconAt(i + 1);
              end;
              if (st = 'highlight') and (nextSt = 'muted') and (Trim(lines[i + 1]) <> '') then
              begin
                if ic = '' then ic := nextIc;
                AddRichCard(lines[i], lines[i + 1], ic);
                Inc(i, 2);
              end
              else if (st = 'highlight') then
              begin
                AddRichCard(lines[i], '', ic);
                Inc(i);
              end
              else if (st = 'muted') then
              begin
                AddRichCard('', lines[i], ic);
                Inc(i);
              end
              else if (ic <> '') then
              begin
                AddRichCard(lines[i], '', ic);
                Inc(i);
              end
              else
              begin
                AddTextFeed(lines[i], cfsNormal);
                Inc(i);
              end;
            end;
          finally
            lines.Free;
          end;
        end
        else if Trim(text) <> '' then
        begin
          if node.VisibledTitleText then
          begin
            title := Trim(RunnerSysToUtf8(node.Text));
            if title <> '' then
              text := title + #13#10 + text;
          end;
          AddTextFeed(text, cfsScene);
        end;
      end;
    finally
      styles.Free;
      icons.Free;
    end;
    EmitNodeAttachments(v2n, True);
  end;
end;

procedure TContextRunnerSession.RebuildOpenNumbers;
var
  i, k: Integer;
  n: TNumberModule;
  rec: TOpenNumberState;
  val, groupName, caption, oldVal, msg: string;

  function FindRec(Nm: TNumberModule): TOpenNumberState;
  var
    j: Integer;
  begin
    Result := nil;
    for j := 0 to FOpenNumbers.Count - 1 do
      if TOpenNumberState(FOpenNumbers[j]).Number = Nm then
        Exit(TOpenNumberState(FOpenNumbers[j]));
  end;

  function IsStillOpen(Nm: TNumberModule): Boolean;
  var
    j: Integer;
  begin
    for j := 0 to FNumbers.Count - 1 do
      if FNumbers[j] = Nm then
        Exit(FEngine.NumberIsOpen(TNumberModule(FNumbers[j])));
    Result := False;
  end;

function ParseDisplayFloat(const S: string): Double;
  begin
    if not TryStrToFloat(Trim(StringReplace(S, ',', '.', [rfReplaceAll])), Result) then
      Result := 0;
  end;

  procedure ApplyNumberDisplayMeta(ARec: TOpenNumberState; Nm: TNumberModule);
  var
    j: Integer;
    vn: TV2Number;
    d: Double;
    sym: string;
  begin
    ARec.DisplayMode := 'value';
    ARec.RangeMin := 0;
    ARec.RangeMax := 100;
    ARec.ImageOn := '';
    ARec.ImageOff := '';
    ARec.OnText := U8Lit('开');
    ARec.OffText := U8Lit('关');
    if (FProject <> nil) and (FProject.Numbers <> nil) and (Nm <> nil) then
    begin
      sym := Trim(RunnerSysToUtf8(Nm.SymbolName));
      for j := 0 to FProject.Numbers.Count - 1 do
      begin
        vn := TV2Number(FProject.Numbers[j]);
        if vn = nil then Continue;
        if (Trim(string(vn.SymbolName)) = sym) or
           ((sym = '') and (Trim(string(vn.Name)) = Trim(ARec.Caption))) then
        begin
          if Trim(string(vn.DisplayMode)) <> '' then
            ARec.DisplayMode := LowerCase(Trim(string(vn.DisplayMode)));
          ARec.RangeMin := vn.RangeMin;
          ARec.RangeMax := vn.RangeMax;
          if ARec.RangeMax <= ARec.RangeMin then ARec.RangeMax := ARec.RangeMin + 100;
          ARec.ImageOn := string(vn.ImageOn);
          ARec.ImageOff := string(vn.ImageOff);
          if Trim(string(vn.OnText)) <> '' then ARec.OnText := string(vn.OnText);
          if Trim(string(vn.OffText)) <> '' then ARec.OffText := string(vn.OffText);
          Break;
        end;
      end;
    end;
    d := ParseDisplayFloat(ARec.LastValue);
    ARec.IsOn := d <> 0;
    if ARec.RangeMax > ARec.RangeMin then
      ARec.Ratio := (d - ARec.RangeMin) / (ARec.RangeMax - ARec.RangeMin)
    else
      ARec.Ratio := 0;
    if ARec.Ratio < 0 then ARec.Ratio := 0;
    if ARec.Ratio > 1 then ARec.Ratio := 1;
  end;

begin
  if FEngine = nil then Exit;
  i := 0;
  while i < FOpenNumbers.Count do
  begin
    if not IsStillOpen(TOpenNumberState(FOpenNumbers[i]).Number) then
    begin
      TOpenNumberState(FOpenNumbers[i]).Free;
      FOpenNumbers.Delete(i);
      Inc(FVersion);
    end
    else
      Inc(i);
  end;

  for i := 0 to FNumbers.Count - 1 do
  begin
    n := TNumberModule(FNumbers[i]);
    if (n = nil) or not FEngine.NumberIsOpen(n) then Continue;
    rec := FindRec(n);
    val := RawToStr(U8Var(n.CurrentValue));
    SplitNumberDescription(RunnerSysToUtf8(n.Description), groupName, caption);
    if rec = nil then
    begin
      rec := TOpenNumberState.Create;
      rec.Number := n;
      rec.GroupName := groupName;
      rec.Caption := caption;
      rec.LastValue := val;
      rec.ChangeTimePostInfo := FEngine.NumberCanPostInfo(n);
      ApplyNumberDisplayMeta(rec, n);
      FOpenNumbers.Add(rec);
      Inc(FVersion);
    end
    else
    begin
      rec.GroupName := groupName;
      rec.Caption := caption;
      if val <> rec.LastValue then
      begin
        oldVal := rec.LastValue;
        rec.LastValue := val;
        if rec.ChangeTimePostInfo and FEngine.NumberChangedTimeInfo then
        begin
          msg := caption + U8Lit(' 从 ') + oldVal + U8Lit(' 变为: ') + val;
          AppendLog(msg);
          AddTextFeed(msg, cfsNumberInfo);
        end;
      end;
      ApplyNumberDisplayMeta(rec, n);
    end;
  end;
end;

procedure TContextRunnerSession.Refresh;
begin
  if FEngine = nil then Exit;
  RebuildLists;
  FCurrentTask := FEngine.CurrentTask;
  RebuildOpenNumbers;
  RefreshScene;
  Inc(FVersion);
end;

procedure TContextRunnerSession.RefreshNow;
begin
  Refresh;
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
  FProjectDir := ExcludeTrailingPathDelimiter(ExpandFileName(ADir));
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
    FModuleKey := MakeModuleKey(ADir);
    FProject := TV2Project.Create;
    stage := 'load json';
    FProject.LoadJsonFile(UTF8String(projFile));
    FClickHistoryEnabled := FProject.ClickHistoryEnabled;
    FClickHistoryStart := Now;
    ClearClickHistory;
    stage := 'pack';
    FPackage := TMS64.Create;
    FProject.Pack(UTF8String(dir + 'resources'), FPackage);
    FPackage.Position := 0;
    stage := 'create engine';
    FEngine := TContextInterfaceDataEngine.Create(FPackage);
    FFeelEnvir := [cfePrimaryState, cfgInteractiveButton, cfgNumberState, cfgSystemMenu];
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
var
  full: TMS64;
  jsonBytes: UTF8String;
  magic: array[0..7] of AnsiChar;
  jsonLen, pkgSize: Integer;
  hasV2: Boolean;
begin
  Result := False;
  FLastError := '';
  ClearLoaded;
  FLog.Clear;
  FProjectDir := ExcludeTrailingPathDelimiter(ExpandFileName(ExtractFileDir(AFile)));
  if not FileExists(AFile) then
  begin
    FLastError := RawToStr(UTF8String('未找到游戏包: ') + U8FromStr(AFile));
    Exit;
  end;
  try
    FSourceName := AFile;
    FModuleKey := MakeModuleKey(AFile);
    full := TMS64.Create;
    try
      full.LoadFromFile(UTF8String(AFile));
      hasV2 := False;
      jsonBytes := '';
      pkgSize := full.Size;
      if full.Size >= 12 then
      begin
        full.Position := full.Size - 12;
        full.ReadBuffer(magic[0], 8);
        full.ReadBuffer(jsonLen, SizeOf(Integer));
        if (magic[0] = 'Z') and (magic[1] = 'C') and (magic[2] = 'T') and
           (magic[3] = 'X') and (magic[4] = '2') and (magic[5] = 'J') and
           (magic[6] = 'P') and (magic[7] = 'K') and
           (jsonLen > 0) and (jsonLen <= full.Size - 12) then
        begin
          pkgSize := full.Size - 12 - jsonLen;
          SetLength(jsonBytes, jsonLen);
          full.Position := pkgSize;
          full.ReadBuffer(jsonBytes[1], jsonLen);
          hasV2 := True;
        end;
      end;
      FPackage := TMS64.Create;
      full.Position := 0;
      FPackage.CopyFrom(full, pkgSize);
      FPackage.Position := 0;
    finally
      full.Free;
    end;
    if hasV2 then
    begin
      FProject := TV2Project.Create;
      FProject.LoadJsonFrom(jsonBytes);
      FClickHistoryEnabled := FProject.ClickHistoryEnabled;
      FClickHistoryStart := Now;
      ClearClickHistory;
    end;
    FEngine := TContextInterfaceDataEngine.Create(FPackage);
    FFeelEnvir := [cfePrimaryState, cfgInteractiveButton, cfgNumberState, cfgSystemMenu];
    AttachEvents;
    if hasV2 then
    begin
      if not BuildRuntimeAndRun then
        Exit;
    end
    else
    begin
      FEngine.Install;
      FEngine.Loaded;
      FEngine.Update;
      Refresh;
    end;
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

procedure TContextRunnerSession.SetAutoNotice(const AText: string);
begin
  if Trim(AText) = '' then Exit;
  FAutoNotice := AText;
  Inc(FAutoNoticeSeq);
end;

function TContextRunnerSession.PickBattleDefaultAction: string;
var
  i: Integer;
  a: TCombatActionInfo;
begin
  Result := FBattleDefaultAction;
  if FBattle = nil then Exit('attack');
  if Result <> '' then
  begin
    for i := 0 to FBattle.ActionCount - 1 do
    begin
      a := FBattle.ActionAt(i);
      if (a <> nil) and a.Enabled and SameText(a.ID, Result) then Exit(Result);
    end;
  end;
  { Fall back to the first enabled non-flee action, then any enabled action. }
  for i := 0 to FBattle.ActionCount - 1 do
  begin
    a := FBattle.ActionAt(i);
    if (a <> nil) and a.Enabled and (not SameText(a.ID, 'flee')) then Exit(a.ID);
  end;
  for i := 0 to FBattle.ActionCount - 1 do
  begin
    a := FBattle.ActionAt(i);
    if (a <> nil) and a.Enabled then Exit(a.ID);
  end;
  Result := '';
end;

function TContextRunnerSession.FindActionText(const AID: string): string;
var
  i: Integer;
  a: TCombatActionInfo;
begin
  Result := '';
  if FBattle = nil then Exit;
  for i := 0 to FBattle.ActionCount - 1 do
  begin
    a := FBattle.ActionAt(i);
    if (a <> nil) and SameText(a.ID, AID) then Exit(a.Text);
  end;
end;

procedure TContextRunnerSession.TickTimers(ADt: Double);
var
  m: TV2MenuDef;
  i, idx, defIdx: Integer;
  it: TV2MenuItem;
  defAct, defText, msg: string;
  ev: TContextClickEvent;
  timerID, jumpID, battleID, battleTitle: string;
begin
  if ADt <= 0 then Exit;

  { 1) Template total time limit: auto exit the template scene with a notice. }
  if (FSceneTimeoutSeconds > 0) and (FSceneTimeoutRemaining > 0) then
  begin
    FSceneTimeoutRemaining := FSceneTimeoutRemaining - ADt;
    if FSceneTimeoutRemaining <= 0 then
    begin
      msg := '';
      if (FSceneTimerNode <> nil) and (Trim(RawToStr(FSceneTimerNode.TimeoutText)) <> '') then
        msg := RawToStr(FSceneTimerNode.TimeoutText)
      else
        msg := U8Lit('【限时结束】模板时间已到，已自动退出。');
      if FSceneTimerNode <> nil then
      begin
        timerID := IntToStr(FSceneTimerNode.ID);
        jumpID := FSceneTimerNode.TimeoutJump;
      end
      else
      begin
        timerID := '';
        jumpID := '';
      end;
      FNextClickSource := 'timeout';
      ev := BeginClickEvent('scene_timeout', timerID, msg, jumpID, -1);
      AppendLog(msg);
      AddTextFeed(msg, cfsSystem);
      SetAutoNotice(msg);
      CloseMenuByID;
      if FBattle <> nil then
      begin
        FBattle.Free;
        FBattle := nil;
        FBattleCallbacksDone := False;
      end;
      FSceneTimeoutSeconds := 0;
      FSceneTimeoutRemaining := 0;
      if (FSceneTimerNode <> nil) and (FSceneTimerNode.TimeoutJump <> '') and (FEngine <> nil) then
        FEngine.NodeJump(SystemString(RawToStr(FSceneTimerNode.TimeoutJump)));
      FSceneTimerNode := nil;
      FLastSceneNode := nil;
      FLastSceneIndex := -1;
      FinishClickEvent(ev, True);
      Inc(FVersion);
      Exit;
    end;
  end;

  { 2) Sub-menu / mini-game question timeout: pick the fixed default answer. }
  if MenuActive then
  begin
    m := FProject.FindMenu(U8FromStr(FOpenMenuID));
    if (m <> nil) and (m.TimeoutSeconds > 0) then
    begin
      FMenuElapsed := FMenuElapsed + ADt;
      if FMenuElapsed >= m.TimeoutSeconds then
      begin
        defIdx := -1;
        for i := 0 to m.Items.Count - 1 do
        begin
          it := TV2MenuItem(m.Items[i]);
          if (not it.Disabled) and (SameText(RawToStr(it.ID), RawToStr(m.DefaultID))) then
          begin
            defIdx := i;
            Break;
          end;
        end;
        if defIdx < 0 then
          for i := 0 to m.Items.Count - 1 do
          begin
            if not TV2MenuItem(m.Items[i]).Disabled then
            begin
              defIdx := i;
              Break;
            end;
          end;
        if defIdx >= 0 then
        begin
          it := TV2MenuItem(m.Items[defIdx]);
          msg := U8Lit('【限时默认】') + IntToStr(m.TimeoutSeconds) +
            U8Lit(' 秒内未选择，已自动选择：') + RawToStr(it.Text);
          AppendLog(msg);
          AddTextFeed(msg, cfsSystem);
          SetAutoNotice(msg);
          FMenuElapsed := 0;
          FNextClickSource := 'timeout';
          ClickMenu(defIdx);
          FNextClickSource := '';
          Exit;
        end;
      end;
    end;
  end;

  { 3) Real-time battle: per-turn default action and whole-battle safety timeout. }
  if (FBattle <> nil) and FBattle.Active and (not FBattle.Finished) then
  begin
    FBattleTotalElapsed := FBattleTotalElapsed + ADt;
    if (FBattleTotalSeconds > 0) and (FBattleTotalElapsed >= FBattleTotalSeconds) then
    begin
      msg := U8Lit('【限时结束】战斗已到总时限，自动收场并返回场景。');
      battleID := FBattle.ID;
      battleTitle := FBattle.Title;
      FNextClickSource := 'timeout';
      ev := BeginClickEvent('battle_timeout', battleID, msg, battleTitle, -1);
      FBattle.ForceTimeoutFinish;
      AppendLog(msg);
      AddTextFeed(msg, cfsSystem);
      SetAutoNotice(msg);
      if not FBattleCallbacksDone then
        NotifyBattleFinished;
      if FEngine <> nil then
      begin
        FEngine.Progress(0.05);
        FEngine.Update;
      end;
      FBattle.Free;
      FBattle := nil;
      FBattleCallbacksDone := False;
      FBattleTurnElapsed := 0;
      FBattleTotalElapsed := 0;
      if FRuntime <> nil then
        FExecutedCalls := FRuntime.ExecutedCalls;
      SyncScriptErrors;
      Refresh;
      FinishClickEvent(ev, True);
      Exit;
    end;
    if FBattleTurnSeconds > 0 then
    begin
      FBattleTurnElapsed := FBattleTurnElapsed + ADt;
      if FBattleTurnElapsed >= FBattleTurnSeconds then
      begin
        defAct := PickBattleDefaultAction;
        if defAct <> '' then
        begin
          defText := FindActionText(defAct);
          if defText = '' then defText := defAct;
          msg := U8Lit('【限时默认】') + IntToStr(FBattleTurnSeconds) +
            U8Lit(' 秒内未操作，已自动选择：') + defText;
          AppendLog(msg);
          AddTextFeed(msg, cfsSystem);
          SetAutoNotice(msg);
          FBattleTurnElapsed := 0;
          FNextClickSource := 'timeout';
          BattleAction(defAct);
          FNextClickSource := '';
          Exit;
        end;
      end;
    end;
  end;
end;

procedure TContextRunnerSession.Progress(ADeltaTime: Double);
var
  battleBlocking: Boolean;
begin
  if FEngine = nil then Exit;
  try
    battleBlocking := (FBattle <> nil) and FBattle.Active and (not FBattle.Finished);
    TickTimers(ADeltaTime);
    if not battleBlocking and ((FBattle = nil) or (not FBattle.Active)) then
    begin
      FEngine.Progress(ADeltaTime);
      FEngine.Update;
    end;
    if FRuntime <> nil then
      FExecutedCalls := FRuntime.ExecutedCalls;
    SyncScriptErrors;
    Refresh;
  except
    on E: Exception do
      FLastError := E.Message;
  end;
end;

procedure TContextRunnerSession.ClearScreen;
begin
  ClearFeed;
  FLastSceneNode := nil;
  FLastSceneIndex := -1;
  Refresh;
end;

function TContextRunnerSession.ClickChoice(AIndex: Integer): Boolean;
var
  n: TContextEngineNodeBase;
  v2sub: TV2Node;
  ev: TContextClickEvent;
  labelText, detailText, targetID: string;
begin
  Result := False;
  if (FEngine = nil) or (AIndex < 0) or (AIndex >= FEngine.InteractiveSubList.Count) then
    Exit;
  n := TContextEngineNodeBase(FEngine.InteractiveSubList[AIndex]);
  if n = nil then Exit;
  v2sub := V2NodeOfObject(n);
  labelText := ChoiceText(AIndex);
  detailText := ChoiceDetail(AIndex);
  if v2sub <> nil then targetID := IntToStr(v2sub.ID) else targetID := '';
  ev := BeginClickEvent('choice', targetID, labelText, detailText, AIndex);
  try
    ClickDefaultSound;
    if (v2sub <> nil) and (v2sub.Sound <> '') then
      CueSound(RawToStr(v2sub.Sound));
    FEngine.Click(n);
    FEngine.Progress(0.05);
    FEngine.Update;
    if v2sub <> nil then
      EmitNodeAttachments(v2sub, False);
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
  FinishClickEvent(ev, Result);
end;

function TContextRunnerSession.NumberClick(AIndex: Integer): Boolean;
var
  n: TNumberModule;
  detail, groupName, caption, labelText: string;
  ev: TContextClickEvent;
begin
  Result := False;
  if (AIndex < 0) or (AIndex >= FNumbers.Count) then
    Exit;
  n := TNumberModule(FNumbers[AIndex]);
  if n = nil then Exit;
  labelText := NumberText(AIndex);
  ev := BeginClickEvent('number', RunnerSysToUtf8(n.SymbolName), labelText,
    RunnerSysToUtf8(n.Description), AIndex);
  try
    if not n.DoClick then
    begin
      detail := RunnerSysToUtf8(n.DetailDescription);
      if Trim(detail) <> '' then
      begin
        SplitNumberDescription(RunnerSysToUtf8(n.Description), groupName, caption);
        detail := caption + ':'#13#10 + detail + #13#10;
        AppendLog(detail);
        AddTextFeed(detail, cfsNumberInfo);
      end;
    end;
    if FEngine <> nil then
    begin
      FEngine.Progress(0.05);
      FEngine.Update;
    end;
    if FRuntime <> nil then
      FExecutedCalls := FRuntime.ExecutedCalls;
    SyncScriptErrors;
    Refresh;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      AppendLog(RawToStr(UTF8String('数值操作失败: ') + U8FromStr(E.Message)));
    end;
  end;
  FinishClickEvent(ev, Result);
end;

function TContextRunnerSession.ClickOpenNumber(AIndex: Integer): Boolean;
var
  rec: TOpenNumberState;
  detail: string;
  ev: TContextClickEvent;
begin
  Result := False;
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Exit;
  rec := TOpenNumberState(FOpenNumbers[AIndex]);
  if (rec = nil) or (rec.Number = nil) then Exit;
  ev := BeginClickEvent('opennumber', rec.GroupName + '.' + rec.Caption,
    rec.Caption + ' = ' + rec.LastValue, rec.GroupName, AIndex);
  try
    if not rec.Number.DoClick then
    begin
      detail := RunnerSysToUtf8(rec.Number.DetailDescription);
      if Trim(detail) <> '' then
      begin
        detail := rec.Caption + ':'#13#10 + detail + #13#10;
        AppendLog(detail);
        AddTextFeed(detail, cfsNumberInfo);
      end;
    end;
    if FEngine <> nil then
    begin
      FEngine.Progress(0.05);
      FEngine.Update;
    end;
    if FRuntime <> nil then
      FExecutedCalls := FRuntime.ExecutedCalls;
    SyncScriptErrors;
    Refresh;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      AppendLog(RawToStr(UTF8String('数值操作失败: ') + U8FromStr(E.Message)));
    end;
  end;
  FinishClickEvent(ev, Result);
end;

function TContextRunnerSession.ClickFeed(AIndex: Integer): Boolean;
var
  it: TContextFeedItem;
  target: TObject;
  procName: string;
  ud: Variant;
  v: Variant;
  ran: Boolean;
  ev: TContextClickEvent;
  evLabel, evDetail: string;
begin
  Result := False;
  if (AIndex < 0) or (AIndex >= FFeed.Count) then Exit;
  it := TContextFeedItem(FFeed[AIndex]);
  if not it.HasClick then Exit;
  target := it.Target;
  procName := it.CallbackName;
  ud := it.UserData;
  evLabel := it.ClickText;
  if Trim(evLabel) = '' then evLabel := it.Text;
  evDetail := it.Text;
  ev := BeginClickEvent('feed', procName, evLabel, evDetail, AIndex);
  // Dynamic click labels/images disappear when one of them is clicked.
  RemoveFeedKind(cfkHighlight, True);
  RemoveFeedKind(cfkImage, True);
  Inc(FFeedVersion);
  Inc(FVersion);
  try
    ClickDefaultSound;
    ran := False;
    if (FRuntime <> nil) and (target <> nil) then
      ran := FRuntime.RunEventForCallback(target, procName, [ud], v);
    if FEngine <> nil then
    begin
      FEngine.Progress(0.05);
      FEngine.Update;
    end;
    if FRuntime <> nil then
      FExecutedCalls := FRuntime.ExecutedCalls;
    SyncScriptErrors;
    Refresh;
    if not ran then
      FLastError := RawToStr(UTF8String('未找到点击回调: ') + U8FromStr(procName))
    else
      FLastError := '';
    Result := ran;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
      AppendLog(RawToStr(UTF8String('交互失败: ') + U8FromStr(E.Message)));
    end;
  end;
  FinishClickEvent(ev, Result);
end;

function TContextRunnerSession.ToggleCurrentTaskCard: Boolean;
var
  i: Integer;
  it: TContextFeedItem;
begin
  Result := False;
  if FCurrentTask = nil then Exit;
  for i := 0 to FFeed.Count - 1 do
  begin
    it := TContextFeedItem(FFeed[i]);
    if (it.Kind = cfkTask) and (it.Task = FCurrentTask) then
    begin
      RemoveTaskCard(FCurrentTask);
      Exit(True);
    end;
  end;
  AddTaskCard(FCurrentTask);
  Result := True;
end;

function TContextRunnerSession.ShowAllDisplayTasks: Integer;
var
  i: Integer;
  t: TTaskBase;
begin
  Result := 0;
  if (FEngine = nil) or (FEngine.Task = nil) then Exit;
  for i := 0 to FEngine.Task.Count - 1 do
  begin
    t := FEngine.Task[i];
    if (t <> nil) and FEngine.TaskCanDisplay(t) then
    begin
      AddTaskCard(t);
      Inc(Result);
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
  i: Integer;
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
      // Legacy load resets the visible feed and re-posts the current scene.
      ClearFeed;
      for i := 0 to FOpenNumbers.Count - 1 do
        TOpenNumberState(FOpenNumbers[i]).Free;
      FOpenNumbers.Clear;
      FLastSceneNode := nil;
      FLastSceneIndex := -1;
      FHeaderText := '';
      Refresh;
      AppendLog(U8Lit('进度已经读取完成'));
      AddTextFeed(U8Lit('进度已经读取完成'), cfsSystem);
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

procedure AppendRaw(var S: string; const Part: string);
var
  n, m: Integer;
begin
  m := Length(Part);
  if m <= 0 then Exit;
  n := Length(S);
  SetLength(S, n + m);
  Move(Part[1], S[n + 1], m);
end;

procedure AppendRawChar(var S: string; C: AnsiChar);
var
  n: Integer;
begin
  n := Length(S);
  SetLength(S, n + 1);
  S[n + 1] := C;
end;

function JsonQuoteRaw(const S: string): string;
var
  i: Integer;
  c: Byte;
begin
  Result := '';
  AppendRawChar(Result, '"');
  for i := 1 to Length(S) do
  begin
    c := Ord(S[i]);
    case S[i] of
      '"': AppendRaw(Result, '\"');
      '\': AppendRaw(Result, '\\');
      #8: AppendRaw(Result, '\b');
      #9: AppendRaw(Result, '\t');
      #10: AppendRaw(Result, '\n');
      #12: AppendRaw(Result, '\f');
      #13: AppendRaw(Result, '\r');
    else
      if c < 32 then
      begin
        AppendRaw(Result, '\u00');
        AppendRaw(Result, IntToHex(c, 2));
      end
      else
        AppendRawChar(Result, S[i]);
    end;
  end;
  AppendRawChar(Result, '"');
end;

function TContextRunnerSession.BeginClickEvent(const AKind, ATargetID, ALabel,
  ADetail: string; AIndex: Integer): TContextClickEvent;
begin
  Result := nil;
  if not FClickHistoryEnabled then
  begin
    FNextClickSource := '';
    Exit;
  end;
  Result := TContextClickEvent.Create;
  Result.Seq := FClickEvents.Count + 1;
  Result.Time := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now);
  Result.ElapsedMs := Trunc((Now - FClickHistoryStart) * 86400000.0);
  Result.Kind := AKind;
  Result.Source := FNextClickSource;
  if Result.Source = '' then
    Result.Source := 'user';
  FNextClickSource := '';
  Result.Index := AIndex;
  Result.TargetID := ATargetID;
  Result.LabelText := ALabel;
  Result.Detail := ADetail;
  Result.SceneBefore := FSceneText;
  Result.TaskBefore := CurrentTaskText;
  if MenuActive then
    Result.MenuBefore := MenuID;
  if (FBattle <> nil) and FBattle.Active and (not FBattle.Finished) then
    Result.BattleBefore := FBattle.ID;
  FClickEvents.Add(Result);
end;

procedure TContextRunnerSession.FinishClickEvent(AEvent: TContextClickEvent;
  AOk: Boolean);
begin
  if AEvent = nil then
    Exit;
  AEvent.Ok := AOk;
  AEvent.SceneAfter := FSceneText;
  if MenuActive then
    AEvent.MenuAfter := MenuID;
  if (FBattle <> nil) and FBattle.Active and (not FBattle.Finished) then
    AEvent.BattleAfter := FBattle.ID;
  AutoSaveClickHistory;
end;

function TContextRunnerSession.ClickEventToJson(AEvent: TContextClickEvent): string;
begin
  Result := '';
  AppendRaw(Result, '{"seq":');
  AppendRaw(Result, IntToStr(AEvent.Seq));
  AppendRaw(Result, ',"time":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.Time));
  AppendRaw(Result, ',"elapsedMs":');
  AppendRaw(Result, IntToStr(AEvent.ElapsedMs));
  AppendRaw(Result, ',"kind":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.Kind));
  AppendRaw(Result, ',"source":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.Source));
  AppendRaw(Result, ',"index":');
  AppendRaw(Result, IntToStr(AEvent.Index));
  AppendRaw(Result, ',"id":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.TargetID));
  AppendRaw(Result, ',"label":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.LabelText));
  AppendRaw(Result, ',"detail":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.Detail));
  AppendRaw(Result, ',"sceneBefore":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.SceneBefore));
  AppendRaw(Result, ',"taskBefore":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.TaskBefore));
  AppendRaw(Result, ',"menuBefore":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.MenuBefore));
  AppendRaw(Result, ',"battleBefore":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.BattleBefore));
  AppendRaw(Result, ',"ok":');
  AppendRaw(Result, LowerCase(BoolToStr(AEvent.Ok, True)));
  AppendRaw(Result, ',"sceneAfter":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.SceneAfter));
  AppendRaw(Result, ',"menuAfter":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.MenuAfter));
  AppendRaw(Result, ',"battleAfter":');
  AppendRaw(Result, JsonQuoteRaw(AEvent.BattleAfter));
  AppendRaw(Result, '}');
end;

procedure TContextRunnerSession.SetButtonCanvas(const ATarget, ASpecJson: string);
var
  t, spec: string;
  i: Integer;
begin
  if FCanvasSpecs = nil then Exit;
  t := LowerCase(Trim(ATarget));
  spec := Trim(ASpecJson);
  if (t = '') or (spec = '') or (spec = '{}') or (spec = 'null') then
  begin
    i := FCanvasSpecs.IndexOfName(t);
    if i >= 0 then FCanvasSpecs.Delete(i);
  end
  else
    FCanvasSpecs.Values[t] := spec;
  Inc(FVersion);
end;

procedure TContextRunnerSession.ClearButtonCanvases;
begin
  if FCanvasSpecs <> nil then
    FCanvasSpecs.Clear;
  Inc(FVersion);
end;

function TContextRunnerSession.ButtonCanvas(const ATarget: string): string;
var
  i: Integer;
begin
  Result := '';
  if FCanvasSpecs = nil then Exit;
  i := FCanvasSpecs.IndexOfName(LowerCase(Trim(ATarget)));
  if i >= 0 then Result := FCanvasSpecs.ValueFromIndex[i];
end;

function TContextRunnerSession.ChoiceCanvas(AIndex: Integer): string;
begin
  Result := ButtonCanvas('choice:' + IntToStr(AIndex));
end;

function TContextRunnerSession.MenuCanvas(AIndex: Integer): string;
begin
  Result := ButtonCanvas('menu:' + IntToStr(AIndex));
end;

function TContextRunnerSession.BattleCanvas(const AActionID: string): string;
begin
  Result := ButtonCanvas('battle:' + LowerCase(Trim(AActionID)));
end;

function TContextRunnerSession.CanvasEvent(const ATarget, AEvent, APayload: string): Boolean;
var
  ev: TContextClickEvent;
  v: Variant;
  evName: string;
begin
  Result := False;
  evName := Trim(AEvent);
  if LowerCase(evName) = '@sound' then
  begin
    CueSound(APayload);
    Exit(True);
  end;
  ev := BeginClickEvent('canvas', ATarget, evName, APayload, -1);
  if (FEngine <> nil) and (FRuntime <> nil) and (evName <> '') then
  begin
    try
      v := Null;
      Result := FRuntime.RunEventForCallback(FEngine.Interactive, evName,
        [Variant(ATarget), Variant(APayload)], v);
    except
      on E: Exception do
      begin
        FLastError := E.Message;
        Result := False;
      end;
    end;
  end;
  FinishClickEvent(ev, Result);
  Inc(FVersion);
end;

procedure TContextRunnerSession.ClearClickHistory;
var
  i: Integer;
begin
  if FClickEvents = nil then Exit;
  for i := 0 to FClickEvents.Count - 1 do
    TContextClickEvent(FClickEvents[i]).Free;
  FClickEvents.Clear;
end;

procedure TContextRunnerSession.SetClickHistoryEnabled(AEnabled: Boolean);
begin
  if FClickHistoryEnabled = AEnabled then Exit;
  FClickHistoryEnabled := AEnabled;
  FNextClickSource := '';
  if AEnabled then
  begin
    ClearClickHistory;
    FClickHistoryStart := Now;
  end;
end;

function TContextRunnerSession.ClickHistoryCount: Integer;
begin
  if FClickEvents = nil then Result := 0
  else Result := FClickEvents.Count;
end;

function TContextRunnerSession.ClickHistoryEventJson(AIndex: Integer): string;
begin
  if (FClickEvents = nil) or (AIndex < 0) or (AIndex >= FClickEvents.Count) then
    Exit('{}');
  Result := ClickEventToJson(TContextClickEvent(FClickEvents[AIndex]));
end;

function TContextRunnerSession.ClickHistoryAutoFile: string;
begin
  if FModuleKey = '' then Exit('');
  Result := IncludeTrailingPathDelimiter(SlotDir) + 'click_history.json';
end;

function TContextRunnerSession.ExportClickHistoryJson: string;
var
  i: Integer;
begin
  Result := '';
  AppendRaw(Result, '{"schema":"zcontext.clickhistory.v1","title":');
  AppendRaw(Result, JsonQuoteRaw(GetTitle));
  AppendRaw(Result, ',"exportedAt":');
  AppendRaw(Result, JsonQuoteRaw(FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now)));
  AppendRaw(Result, ',"enabled":');
  AppendRaw(Result, LowerCase(BoolToStr(FClickHistoryEnabled, True)));
  AppendRaw(Result, ',"count":');
  AppendRaw(Result, IntToStr(ClickHistoryCount));
  AppendRaw(Result, ',"events":[');
  for i := 0 to FClickEvents.Count - 1 do
  begin
    if i > 0 then
      AppendRaw(Result, ',');
    AppendRaw(Result, ClickEventToJson(TContextClickEvent(FClickEvents[i])));
  end;
  AppendRaw(Result, ']}');
end;

function TContextRunnerSession.SaveClickHistory(const AFile: string): Boolean;
const
  UTF8_BOM: array[0..2] of Byte = ($EF, $BB, $BF);
var
  fs: TFileStream;
  data: string;
begin
  Result := False;
  if Trim(AFile) = '' then Exit;
  try
    data := ExportClickHistoryJson;
    fs := TFileStream.Create(AFile, fmCreate);
    try
      fs.WriteBuffer(UTF8_BOM[0], SizeOf(UTF8_BOM));
      if Length(data) > 0 then
        fs.WriteBuffer(data[1], Length(data));
    finally
      fs.Free;
    end;
    Result := True;
  except
    Result := False;
  end;
end;

procedure TContextRunnerSession.AutoSaveClickHistory;
var
  p: string;
begin
  if not FClickHistoryEnabled then Exit;
  p := ClickHistoryAutoFile;
  if p = '' then Exit;
  try
    ForceDirectories(ExtractFileDir(p));
    SaveClickHistory(p);
  except
    { best-effort persistence; export still works from memory }
  end;
end;

function TContextRunnerSession.DefaultSaveRoot: string;
var
  p: string;
begin
  {$IFDEF MSWINDOWS}
  p := GetEnvironmentVariable('LOCALAPPDATA');
  if p = '' then p := GetEnvironmentVariable('USERPROFILE');
  {$ELSE}
  p := GetEnvironmentVariable('HOME');
  {$ENDIF}
  if p = '' then p := '.';
  {$IFDEF MSWINDOWS}
  Result := IncludeTrailingPathDelimiter(p) + 'ZContextRunner' + PathDelim + 'saves';
  {$ELSE}
  Result := IncludeTrailingPathDelimiter(p) + '.zcontext-runner' + PathDelim + 'saves';
  {$ENDIF}
end;

function TContextRunnerSession.GetSaveRootDir: string;
begin
  if FSaveRootDir <> '' then
    Result := FSaveRootDir
  else
    Result := DefaultSaveRoot;
end;

function TContextRunnerSession.SlotDir: string;
begin
  Result := IncludeTrailingPathDelimiter(GetSaveRootDir) + FModuleKey;
end;

function TContextRunnerSession.SlotPath(N: Integer): string;
begin
  Result := SlotDir + PathDelim + 'slot' + IntToStr(N) + '.state';
end;

function TContextRunnerSession.SlotExists(N: Integer): Boolean;
begin
  Result := (N >= 1) and (N <= ContextRunnerSlotCount) and (FModuleKey <> '') and FileExists(SlotPath(N));
end;

function TContextRunnerSession.SlotInfo(N: Integer): string;
var
  age: LongInt;
begin
  Result := '';
  if not SlotExists(N) then Exit;
  age := FileAge(SlotPath(N));
  if age < 0 then Exit;
  Result := U8Lit('时间 ') + FormatDateTime('yyyy-mm-dd hh:nn:ss', FileDateToDateTime(age));
end;

function TContextRunnerSession.SaveSlot(N: Integer): Boolean;
begin
  Result := False;
  if (N < 1) or (N > ContextRunnerSlotCount) or (FModuleKey = '') then Exit;
  try
    if not ForceDirectories(SlotDir) then
    begin
      FLastError := RawToStr(UTF8String('无法创建存档目录: ') + U8FromStr(SlotDir));
      Exit;
    end;
    if not SaveState(SlotPath(N)) then Exit;
    AppendLog(U8Lit('进度已经保存'));
    AddTextFeed(U8Lit('进度已经保存'), cfsSystem);
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := E.Message;
    end;
  end;
end;

function TContextRunnerSession.LoadSlot(N: Integer): Boolean;
begin
  Result := False;
  if not SlotExists(N) then
  begin
    FLastError := U8Lit('空存档');
    Exit;
  end;
  Result := LoadState(SlotPath(N));
end;

function TContextRunnerSession.GetCanSave: Boolean;
begin
  Result := (FEngine <> nil) and FEngine.CanSavedState;
end;

function TContextRunnerSession.ChoiceCount: Integer;
begin
  if FEngine = nil then
    Result := 0
  else
    Result := FEngine.InteractiveSubList.Count;
end;

function TContextRunnerSession.ChoiceColumns: Integer;
var
  n: TV2Node;
begin
  Result := 1;
  if FProject = nil then Exit;
  if (FEngine <> nil) and (FEngine.Interactive <> nil) then
  begin
    n := FindV2NodeByEnginePath(RunnerSysToUtf8(TContextEngineNodeBase(FEngine.Interactive).Path));
    if (n <> nil) and (n.ChoiceColumns >= 1) and (n.ChoiceColumns <= 3) then
      Exit(n.ChoiceColumns);
  end;
  Result := 1;
  if FProject.Appearance <> nil then
  begin
    Result := FProject.Appearance.ChoiceColumns;
    if Result < 1 then Result := 1;
    if Result > 3 then Result := 3;
  end;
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

function TContextRunnerSession.ChoiceDetail(AIndex: Integer): string;
var
  n: TContextEngineInteractiveSubNode;
begin
  Result := '';
  if (FEngine = nil) or (AIndex < 0) or (AIndex >= FEngine.InteractiveSubList.Count) then
    Exit;
  n := TContextEngineInteractiveSubNode(FEngine.InteractiveSubList[AIndex]);
  if n = nil then Exit;
  if Trim(n.detail) <> '' then
    Result := RunnerSysToUtf8(FEngine.Macro(n.detail));
end;

function TContextRunnerSession.ChoiceVisible(AIndex: Integer): Boolean;
var
  n: TContextEngineInteractiveSubNode;
begin
  Result := False;
  if (FEngine = nil) or (AIndex < 0) or (AIndex >= FEngine.InteractiveSubList.Count) then
    Exit;
  n := TContextEngineInteractiveSubNode(FEngine.InteractiveSubList[AIndex]);
  if n = nil then Exit;
  Result := n.Visible;
end;

function TContextRunnerSession.ChoiceIsPopupBack(AIndex: Integer): Boolean;
begin
  Result := False;
  if (FEngine = nil) or (AIndex < 0) or (AIndex >= FEngine.InteractiveSubList.Count) then
    Exit;
  Result := FEngine.InteractiveSubList[AIndex] is TContextEngineInteractivePopupBackNode;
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

function TContextRunnerSession.OpenNumberCount: Integer;
begin
  Result := FOpenNumbers.Count;
end;

function TContextRunnerSession.OpenNumberGroup(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Result := ''
  else Result := TOpenNumberState(FOpenNumbers[AIndex]).GroupName;
end;

function TContextRunnerSession.OpenNumberName(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Result := ''
  else Result := TOpenNumberState(FOpenNumbers[AIndex]).Caption;
end;

function TContextRunnerSession.OpenNumberValue(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Result := ''
  else Result := TOpenNumberState(FOpenNumbers[AIndex]).LastValue;
end;

function TContextRunnerSession.OpenNumberDesc(AIndex: Integer): string;
var
  rec: TOpenNumberState;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Exit('');
  rec := TOpenNumberState(FOpenNumbers[AIndex]);
  Result := rec.GroupName + '.' + rec.Caption;
end;

function TContextRunnerSession.OpenNumberClickable(AIndex: Integer): Boolean;
var
  rec: TOpenNumberState;
begin
  Result := False;
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Exit;
  rec := TOpenNumberState(FOpenNumbers[AIndex]);
  Result := (rec.Number <> nil) and rec.Number.ScriptIsActivted;
end;

function TContextRunnerSession.OpenNumberDisplay(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Result := 'value'
  else
  begin
    Result := TOpenNumberState(FOpenNumbers[AIndex]).DisplayMode;
    if Result = '' then Result := 'value';
  end;
end;

function TContextRunnerSession.OpenNumberRangeMin(AIndex: Integer): Double;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Result := 0
  else Result := TOpenNumberState(FOpenNumbers[AIndex]).RangeMin;
end;

function TContextRunnerSession.OpenNumberRangeMax(AIndex: Integer): Double;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Result := 100
  else Result := TOpenNumberState(FOpenNumbers[AIndex]).RangeMax;
end;

function TContextRunnerSession.OpenNumberRatio(AIndex: Integer): Double;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Result := 0
  else Result := TOpenNumberState(FOpenNumbers[AIndex]).Ratio;
end;

function TContextRunnerSession.OpenNumberIsOn(AIndex: Integer): Boolean;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Result := False
  else Result := TOpenNumberState(FOpenNumbers[AIndex]).IsOn;
end;

function TContextRunnerSession.OpenNumberImageOn(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Result := ''
  else Result := TOpenNumberState(FOpenNumbers[AIndex]).ImageOn;
end;

function TContextRunnerSession.OpenNumberImageOff(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Result := ''
  else Result := TOpenNumberState(FOpenNumbers[AIndex]).ImageOff;
end;

function TContextRunnerSession.OpenNumberOnText(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Result := ''
  else Result := TOpenNumberState(FOpenNumbers[AIndex]).OnText;
end;

function TContextRunnerSession.OpenNumberOffText(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= FOpenNumbers.Count) then Result := ''
  else Result := TOpenNumberState(FOpenNumbers[AIndex]).OffText;
end;

function TContextRunnerSession.TaskCount: Integer;
begin
  Result := FTasks.Count;
end;

function TContextRunnerSession.TaskStarted(AIndex: Integer): Boolean;
var
  t: TTaskBase;
begin
  Result := False;
  if (AIndex < 0) or (AIndex >= FTasks.Count) then Exit;
  t := TTaskBase(FTasks[AIndex]);
  Result := (t <> nil) and (t.IsOpened or t.IsFinished);
end;

function TContextRunnerSession.TaskFinished(AIndex: Integer): Boolean;
var
  t: TTaskBase;
begin
  Result := False;
  if (AIndex < 0) or (AIndex >= FTasks.Count) then Exit;
  t := TTaskBase(FTasks[AIndex]);
  Result := (t <> nil) and t.IsFinished;
end;

function TContextRunnerSession.TaskText(AIndex: Integer): string;
var
  t: TTaskBase;
  st, title: UTF8String;
begin
  Result := '';
  if (AIndex < 0) or (AIndex >= FTasks.Count) then Exit;
  t := TTaskBase(FTasks[AIndex]);
  if t = nil then Exit;
  if t.IsFinished then st := UTF8String('已完成')
  else if t.IsOpened then st := UTF8String('进行中')
  else st := UTF8String('未开启');
  { 任务页显示任务自己的可读名称，而不是 T_ 开头的内部 ID；Text 为空时才回退 Name。 }
  title := U8FromSys(Trim(t.Text));
  if title = '' then title := U8FromSys(t.Name);
  Result := RawToStr(title + UTF8String('  [') + st + UTF8String(']'));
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
  if t.IsFinished then st := U8Lit('已完成')
  else if t.IsOpened then st := U8Lit('进行中')
  else st := U8Lit('未开启');
  sl := TStringList.Create;
  try
    { 标题行已经显示任务名称与状态；这里只放任务说明与进度，避免重复或暴露 T_ 内部 ID。 }
    if t.Description.Count > 0 then
    begin
      sl.Add(U8Lit('任务说明：'));
      for i := 0 to t.Description.Count - 1 do
        if Trim(RunnerSysToUtf8(t.Description[i])) <> '' then
          sl.Add(RunnerSysToUtf8(t.Description[i]));
    end;
    txt := Trim(RunnerSysToUtf8(t.StateInformation));
    if txt <> '' then
    begin
      if sl.Count > 0 then sl.Add('');
      sl.Add(U8Lit('任务进度：') + txt);
    end;
    if (sl.Count = 0) and (Trim(st) <> '') then
      sl.Add(U8Lit('状态：') + st);
    Result := TrimRight(sl.Text);
  finally
    sl.Free;
  end;
end;

function TContextRunnerSession.FeedCount: Integer;
begin
  Result := FFeed.Count;
end;

function TContextRunnerSession.FeedItem(AIndex: Integer): TContextFeedItem;
begin
  if (AIndex < 0) or (AIndex >= FFeed.Count) then Result := nil
  else Result := TContextFeedItem(FFeed[AIndex]);
end;

function TContextRunnerSession.FeedKindName(AIndex: Integer): string;
var
  it: TContextFeedItem;
begin
  Result := '';
  it := FeedItem(AIndex);
  if it = nil then Exit;
  case it.Kind of
    cfkText: Result := 'text';
    cfkHighlight: Result := 'highlight';
    cfkImage: Result := 'image';
    cfkTask: Result := 'task';
    cfkVideo: Result := 'video';
    cfkRich: Result := 'rich';
  end;
end;

function TContextRunnerSession.FeedTitle(AIndex: Integer): string;
var
  it: TContextFeedItem;
begin
  Result := '';
  it := FeedItem(AIndex);
  if it = nil then Exit;
  case it.Kind of
    cfkText: Result := it.Text;
    cfkHighlight: Result := it.LeftText + it.ClickText + it.RightText;
    cfkImage: Result := it.TopText;
    cfkVideo: Result := it.TopText;
    cfkRich: Result := it.TopText;
    cfkTask:
      begin
        if it.Task = nil then Exit;
        if FEngine <> nil then
          Result := U8Lit('任务：') + RunnerSysToUtf8(FEngine.Macro(it.Task.Text)) + ' ' +
            RunnerSysToUtf8(FEngine.GetTaskStateInformation(it.Task))
        else
          Result := U8Lit('任务：') + RunnerSysToUtf8(it.Task.Text);
      end;
  end;
end;

function TContextRunnerSession.FeedBody(AIndex: Integer): string;
var
  it: TContextFeedItem;
begin
  Result := '';
  it := FeedItem(AIndex);
  if it = nil then Exit;
  if it.Kind = cfkTask then
  begin
    if (it.Task <> nil) and (FEngine <> nil) then
      Result := RunnerSysToUtf8(FEngine.Macro(it.Task.Description.Text))
    else if it.Task <> nil then
      Result := RunnerSysToUtf8(it.Task.Description.Text);
  end
  else if it.Kind = cfkImage then
    Result := it.BottomText
  else if it.Kind = cfkVideo then
    Result := it.BottomText
  else if it.Kind = cfkRich then
    Result := it.BottomText;
end;

function TContextRunnerSession.FeedProgress(AIndex: Integer): Integer;
var
  it: TContextFeedItem;
begin
  Result := 0;
  it := FeedItem(AIndex);
  if (it <> nil) and (it.Kind = cfkTask) and (it.Task <> nil) then
    Result := it.Task.PercentageProgress;
end;

function TContextRunnerSession.FeedHasClick(AIndex: Integer): Boolean;
var
  it: TContextFeedItem;
begin
  it := FeedItem(AIndex);
  Result := (it <> nil) and it.HasClick;
end;

function TContextRunnerSession.FeedPlainText(AIndex: Integer): string;
var
  it: TContextFeedItem;
begin
  Result := '';
  it := FeedItem(AIndex);
  if it = nil then Exit;
  case it.Kind of
    cfkText: Result := it.Text;
    cfkHighlight: Result := '[' + it.LeftText + '<' + it.ClickText + '>' + it.RightText + ']';
    cfkImage: Result := '[' + it.TopText + ' | ' + it.ImageFile + ' | ' + it.BottomText + ']';
    cfkVideo: Result := '[' + it.TopText + ' | ' + it.VideoFile + ' | ' + it.BottomText + ']';
    cfkTask: Result := '[' + FeedTitle(AIndex) + ' ' + IntToStr(FeedProgress(AIndex)) + '%]' + #13#10 + FeedBody(AIndex);
  end;
end;

function TContextRunnerSession.CurrentTaskText: string;
begin
  Result := '';
  if (FCurrentTask = nil) or (FEngine = nil) then Exit;
  Result := U8Lit('任务：') + RunnerSysToUtf8(FEngine.Macro(FCurrentTask.Text)) + ' ' +
    RunnerSysToUtf8(FEngine.GetTaskStateInformation(FCurrentTask));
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