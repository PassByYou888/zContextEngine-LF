{ ****************************************************************************** }
{ * Interactive System                                                         * }
{ ****************************************************************************** }
unit Z.ContextEngine.Interface_LIB;

{$DEFINE FPC_DELPHI_MODE}
{$I ..\Z.Define.inc}

interface

uses SysUtils, Variants, DateUtils, Math,

  Z.Core,

  Z.ContextEngine.InteractiveNode, Z.ContextEngine.Node,
  Z.DFE, Z.ZDB.HashField_LIB,

  Z.ZDB, Z.MemoryStream,
  Z.Status, Z.ZDB.HashItem_LIB, Z.ContextEngine.Task, Z.ContextEngine.NM_LIB, Z.TextDataEngine,
  Z.ListEngine, Z.UnicodeMixedLib, Z.PascalStrings, Z.UPascalStrings;

type
  TContextInterfaceDataEngine = class;

  TContextFeelEnviroment = (cfePrimaryState, cfgInteractiveButton, cfgNumberState, cfgSystemMenu);
  TContextFeelEnviroments = set of TContextFeelEnviroment;

  TClickNotify = procedure(UserData: Variant);
  TClickNotifyObject = procedure(UserData: Variant) of object;

  TShowTask = procedure(Sender: TContextInterfaceDataEngine; t: TTaskBase) of object;

  TUpdateFeelEnvir = procedure(Sender: TContextInterfaceDataEngine; E: TContextFeelEnviroments) of object;

  TSetHeaderInfo = procedure(Sender: TContextInterfaceDataEngine; Textinfo: SystemString) of object;

  TPostTextInfo = procedure(Sender: TContextInterfaceDataEngine; Textinfo: SystemString) of object;
  TPostObjectTextInfo = procedure(Sender: TContextInterfaceDataEngine; Obj: TCore_Object; Textinfo: SystemString) of object;

  TPostHighlightTextInfo = procedure(Sender: TContextInterfaceDataEngine; LeftTextinfo, ClickText, RightTextInfo: SystemString;
    DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify) of object;
  TPostObjectHighlightTextInfo = procedure(Sender: TContextInterfaceDataEngine; Obj: TCore_Object; LeftTextinfo, ClickText, RightTextInfo: SystemString;
    DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify) of object;

  TPostImageInfo = procedure(Sender: TContextInterfaceDataEngine; TopText, ImageFileName, BottomText: SystemString;
    DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify) of object;
  TPostObjectImageInfo = procedure(Sender: TContextInterfaceDataEngine; Obj: TCore_Object; TopText, ImageFileName, BottomText: SystemString;
    DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify) of object;
  TPostVideoInfo = procedure(Sender: TContextInterfaceDataEngine; TopText, VideoFileName, BottomText: SystemString;
    DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify) of object;
  TPostBubbleMediaInfo = procedure(Sender: TContextInterfaceDataEngine; Textinfo, MediaFileName: SystemString;
    IsVideo, Fullscreen: Boolean) of object;
  TContextExtCommand = procedure(Sender: TContextInterfaceDataEngine; const Cmd, Arg: SystemString) of object;

  TContextInterfaceNotify = procedure(Sender: TContextInterfaceDataEngine) of object;

  TOpenNumberMoudleInterfaceNotify = procedure(Sender: TContextInterfaceDataEngine; nm: TNumberModule; ChangeTimePostInfo: Boolean) of object;
  TCloseNumberMoudleInterfaceNotify = procedure(Sender: TContextInterfaceDataEngine; nm: TNumberModule) of object;

  TTaskInterfaceNotify = procedure(Sender: TContextInterfaceDataEngine; Task: TTaskBase) of object;

  TQuitNotify = procedure(Sender: TContextInterfaceDataEngine) of object;

  TContextInterfaceDataEngine = class(TCore_Persistent_Intermediate)
  protected
    FRootNode: TContextEngineNodeBase;
    FInteractive: TContextEngineInteractiveNode;
    FTask: TTaskBase;
    FCurrentTask: TTaskBase;
    FNumber: TNumberModuleList;
    FResFileEngine: TObjectDataManager;
    FResFileList: TObjectDataHashItem;
    FConfigure: TSectionTextData;
    FInteractiveText: SystemString;
    FLoadedCompleted: Boolean;
    FCanSavedState: Boolean;
    FNumberChangedTimeInfo: Boolean;
    FTaskOpenInfo: Boolean;
    FTaskFinishInfo: Boolean;
    FDebugEnabled: Boolean;
    FGameSpeed: Double;

    FOriginPackageMD5: TMD5;
    FTitle, FStateFilePrefix, FAuthor, FWeb: SystemString;
    FWelcomeInfo: TCore_Strings;

    FInteractiveSubList: TCore_ListForObj;
    FInteractiveStates: TCore_ListForObj;

    FPushStateList: TCore_ListForObj;

    FOnShowTask: TShowTask;
    FOnUpdateFeelEnvir: TUpdateFeelEnvir;
    FOnSetHeader: TSetHeaderInfo;

    FOnPostTextInfo: TPostTextInfo;
    FOnPostObjectTextInfo: TPostObjectTextInfo;
    FOnPostHighlightText: TPostHighlightTextInfo;
    FOnPostObjectHighlightText: TPostObjectHighlightTextInfo;
    FOnPostImage: TPostImageInfo;
    FOnPostObjectImage: TPostObjectImageInfo;
    FOnPostVideo: TPostVideoInfo;
    FOnPostBubbleMedia: TPostBubbleMediaInfo;
    FOnExtCommand: TContextExtCommand;
    FOnClearHighlightText: TContextInterfaceNotify;
    FOnClearImage: TContextInterfaceNotify;

    FOnAllStateUpdate: TContextInterfaceNotify;
    FOnUpdate: TContextInterfaceNotify;
    FOnClear: TContextInterfaceNotify;
    FOnOpenNumber: TOpenNumberMoudleInterfaceNotify;
    FOnCloseNumber: TCloseNumberMoudleInterfaceNotify;
    FOnTaskFinish: TTaskInterfaceNotify;
    FOnTaskUnFinish: TTaskInterfaceNotify;
    FOnTaskOpen: TTaskInterfaceNotify;
    FOnTaskClose: TTaskInterfaceNotify;
    FOnCurrentTask: TTaskInterfaceNotify;

    FOnQuit: TQuitNotify;

    procedure TaskFinishEvent(Sender: TTaskBase);
    procedure TaskUnFinishEvent(Sender: TTaskBase);
    procedure TaskOpenEvent(Sender: TTaskBase);
    procedure TaskCloseEvent(Sender: TTaskBase);
    procedure SetCurrentTask(const Value: TTaskBase);
  public
    constructor Create(GamePackage: TCore_Stream); virtual;
    destructor Destroy; override;

    procedure Install;

    procedure Loaded; overload;
    procedure Loaded(StateFile: SystemString); overload;

    procedure Progress(deltaTime: Double);

    function TaskCanDisplay(t: TTaskBase): Boolean;

    procedure GetOpenNumber(output: TCore_ListForObj);
    function NumberCanPostInfo(nm: TNumberModule): Boolean;
    function NumberIsOpen(nm: TNumberModule): Boolean;
    procedure OpenNumber(nm: TNumberModule; ChangeTimePostInfo: Boolean);
    procedure CloseNumber(nm: TNumberModule);
    procedure GetOpenedNumberList(output: TCore_Strings);
    function GetOpenedNumberCounter: Integer;
    procedure CloseAllNumber;

    procedure ShowTask(t: TTaskBase);

    procedure SetFeelEnviroments;
    procedure SetDefaultFeelEnviroments;
    procedure SetCustomEnviroments(APrimaryState, AInteractiveButton, ANumberState, ASystemMenu: Boolean);
    procedure Clear;

    procedure SetHeaderInfo(const Textinfo: SystemString);

    procedure DisableSaveState;
    procedure EnabledSaveState;

    procedure PushState;
    procedure PopState;

    procedure Quit;

    procedure NodeJump(Path: SystemString);
    procedure PopupJump(Path: SystemString);
    function PopupBack: TContextEngineInteractiveNode;
    function InternalPopupBack: TContextEngineInteractiveNode;
    function CanPopupBack: Boolean;
    procedure Click(n: TContextEngineNodeBase);
    procedure InternalClick(n: TContextEngineNodeBase; TriggerOnJump: Boolean); // no interface script
    procedure Update;
    function Macro(s: SystemString): SystemString;
    function NodeIsActive(n: TContextEngineNodeBase): Boolean;

    property Title: SystemString read FTitle;
    property Author: SystemString read FAuthor;
    property Web: SystemString read FWeb;
    property WelcomeInfo: TCore_Strings read FWelcomeInfo;
    property OriginPackageMD5: TMD5 read FOriginPackageMD5;

    function GetTaskStateInformation(t: TTaskBase): SystemString;

    function GetClickInteractiveNode(n: TContextEngineNodeBase): TContextEngineInteractiveNode;

    procedure GetTaskFlags(Flags: TCore_Strings);

    procedure error(const s: SystemString);
    procedure PostTextInfo(const Textinfo: SystemString);
    procedure PostObjectTextInfo(Obj: TCore_Object; const Textinfo: SystemString);

    procedure PostHighlightText(LeftTextinfo, ClickText, RightTextInfo: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
    procedure PostObjectHighlightText(Obj: TCore_Object; LeftTextinfo, ClickText, RightTextInfo: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
    procedure PostImage(TopText, ImageFileName, BottomText: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
    procedure PostObjectImage(Obj: TCore_Object; TopText, ImageFileName, BottomText: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
    procedure PostVideo(TopText, VideoFileName, BottomText: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
    { Post a feed bubble with an attached image/video. Fullscreen is authored by the poster:
      when True the media is clickable and opens a full-screen zoomable viewer. }
    procedure PostBubbleMedia(const Textinfo, MediaFileName: SystemString; IsVideo, Fullscreen: Boolean);
    procedure ExtCommand(const Cmd, Arg: SystemString);
    procedure PlaySound(const Name: SystemString);
    procedure PlayMusic(const Name: SystemString);
    procedure StopMusic;
    procedure OpenMenu(const MenuID: SystemString);
    procedure CloseMenu;
    procedure StartBattle(const BattleID: SystemString);
    procedure ClearHighlightText;
    procedure ClearImage;
    procedure ClearHighlightTextAndImage;

    function ExistsResourceStream(fn: SystemString): Boolean;
    function GetResourceStream(fn: SystemString): TCore_Stream;

    procedure SaveState(DataFrame: TDFE);
    procedure LoadState(DataFrame: TDFE);

    procedure SaveToStream(stream: TCore_Stream);
    procedure LoadFromStream(stream: TCore_Stream);

    procedure SaveToFile(n: SystemString);
    function LoadFromFile(n: SystemString): Boolean;
    function CanLoadFile(n: SystemString): Boolean;
    function GetCanLoadFileTime(n: SystemString): TDateTime;

    class function OpenModule(FileName: SystemString): TContextInterfaceDataEngine; overload;
    class function OpenModule(stream: TCore_Stream): TContextInterfaceDataEngine; overload;

    property InteractiveText: SystemString read FInteractiveText;
    property Interactive: TContextEngineInteractiveNode read FInteractive;
    property RootNode: TContextEngineNodeBase read FRootNode;
    property Task: TTaskBase read FTask;
    property CurrentTask: TTaskBase read FCurrentTask write SetCurrentTask;
    property Number: TNumberModuleList read FNumber;
    property InteractiveSubList: TCore_ListForObj read FInteractiveSubList;
    property CanSavedState: Boolean read FCanSavedState;
    property NumberChangedTimeInfo: Boolean read FNumberChangedTimeInfo write FNumberChangedTimeInfo;
    property TaskOpenInfo: Boolean read FTaskOpenInfo write FTaskOpenInfo;
    property TaskFinishInfo: Boolean read FTaskFinishInfo write FTaskFinishInfo;
    property DebugEnabled: Boolean read FDebugEnabled write FDebugEnabled;
    property GameSpeed: Double read FGameSpeed write FGameSpeed;

    property OnShowTask: TShowTask read FOnShowTask write FOnShowTask;
    property OnUpdateFeelEnvir: TUpdateFeelEnvir read FOnUpdateFeelEnvir write FOnUpdateFeelEnvir;
    property OnSetHeader: TSetHeaderInfo read FOnSetHeader write FOnSetHeader;

    property OnPostTextInfo: TPostTextInfo read FOnPostTextInfo write FOnPostTextInfo;
    property OnPostObjectTextInfo: TPostObjectTextInfo read FOnPostObjectTextInfo write FOnPostObjectTextInfo;
    property OnPostHighlightText: TPostHighlightTextInfo read FOnPostHighlightText write FOnPostHighlightText;
    property OnPostObjectHighlightText: TPostObjectHighlightTextInfo read FOnPostObjectHighlightText write FOnPostObjectHighlightText;
    property OnPostImage: TPostImageInfo read FOnPostImage write FOnPostImage;
    property OnPostObjectImage: TPostObjectImageInfo read FOnPostObjectImage write FOnPostObjectImage;
    property OnPostVideo: TPostVideoInfo read FOnPostVideo write FOnPostVideo;
    property OnPostBubbleMedia: TPostBubbleMediaInfo read FOnPostBubbleMedia write FOnPostBubbleMedia;
    property OnExtCommand: TContextExtCommand read FOnExtCommand write FOnExtCommand;
    property OnClearHighlightText: TContextInterfaceNotify read FOnClearHighlightText write FOnClearHighlightText;
    property OnClearImage: TContextInterfaceNotify read FOnClearImage write FOnClearImage;

    property OnUpdate: TContextInterfaceNotify read FOnUpdate write FOnUpdate;
    property OnClear: TContextInterfaceNotify read FOnClear write FOnClear;
    property OnOpenNumber: TOpenNumberMoudleInterfaceNotify read FOnOpenNumber write FOnOpenNumber;
    property OnCloseNumber: TCloseNumberMoudleInterfaceNotify read FOnCloseNumber write FOnCloseNumber;

    property OnTaskFinish: TTaskInterfaceNotify read FOnTaskFinish write FOnTaskFinish;
    property OnTaskUnFinish: TTaskInterfaceNotify read FOnTaskUnFinish write FOnTaskUnFinish;
    property OnTaskOpen: TTaskInterfaceNotify read FOnTaskOpen write FOnTaskOpen;
    property OnTaskClose: TTaskInterfaceNotify read FOnTaskClose write FOnTaskClose;
    property OnCurrentTask: TTaskInterfaceNotify read FOnCurrentTask write FOnCurrentTask;

    property OnAllStateUpdate: TContextInterfaceNotify read FOnAllStateUpdate write FOnAllStateUpdate;
    property OnQuit: TQuitNotify read FOnQuit write FOnQuit;
  end;

const
  AllContextFeelEnviroments: TContextFeelEnviroments = [cfePrimaryState, cfgInteractiveButton, cfgNumberState, cfgSystemMenu];

function RandomRange(const AFrom, ATo: Integer): Integer;
function NMVarToStr(v: Variant): SystemString;
function GetDMAsString(DM: TNumberModule): SystemString;

function MultipleMatch(SourceStr, TargetStr: SystemString): Boolean;
function StringMD5Char(const Value: SystemString): SystemString;
function StringCRC16(const Value: SystemString): Word;
function String2CRC32(const Value: SystemString): Cardinal;

function GetFirstStr(aStr: SystemString; SpaceStr: SystemString): SystemString;
function GetLastStr(aStr: SystemString; SpaceStr: SystemString): SystemString;
function DeleteFirstStr(aStr: SystemString; SpaceStr: SystemString): SystemString;
function DeleteLastStr(aStr: SystemString; SpaceStr: SystemString): SystemString;
function GetIndexStrCount(aStr: SystemString; SpaceStr: SystemString): Integer;
function GetIndexStr(aStr: SystemString; SpaceStr: SystemString; index: Integer): SystemString;

function IncMilliSecond2DateTime(const AValue: TDateTime; const ANumberOfMilliSeconds: Int64): TDateTime;
function LongDateToStr(const AValue: TDateTime): SystemString;
function LongTimeToStr(const AValue: TDateTime): SystemString;
function StrToLongDateTime(const aStr: SystemString): TDateTime;

var
  DefaultDocumentPath: SystemString = '';

implementation

function RandomRange(const AFrom, ATo: Integer): Integer;
begin
  if AFrom > ATo then
      Result := MT19937Rand32(AFrom + 1 - ATo) + ATo
  else
      Result := MT19937Rand32(ATo + 1 - AFrom) + AFrom;
end;

function NMVarToStr(v: Variant): SystemString;
begin
  if VarIsFloat(v) then
      Result := Format('%d', [Round(Double(v))])
  else
      Result := VarToStr(v);
end;

function GetDMAsString(DM: TNumberModule): SystemString;
begin
  Result := NMVarToStr(DM.CurrentValue);
end;

function MultipleMatch(SourceStr, TargetStr: SystemString): Boolean;
begin
  Result := umlMultipleMatch(SourceStr, TargetStr);
end;

function StringMD5Char(const Value: SystemString): SystemString;
begin
  Result := umlStringMD5(Value).Text;
end;

function StringCRC16(const Value: SystemString): Word;
begin
  Result := umlStringCRC16(Value);
end;

function String2CRC32(const Value: SystemString): Cardinal;
begin
  Result := umlString2CRC32(Value);
end;

function GetFirstStr(aStr: SystemString; SpaceStr: SystemString): SystemString;
begin
  Result := umlGetFirstStr(aStr, SpaceStr).Text;
end;

function GetLastStr(aStr: SystemString; SpaceStr: SystemString): SystemString;
begin
  Result := umlGetLastStr(aStr, SpaceStr).Text;
end;

function DeleteFirstStr(aStr: SystemString; SpaceStr: SystemString): SystemString;
begin
  Result := umlDeleteFirstStr(aStr, SpaceStr).Text;
end;

function DeleteLastStr(aStr: SystemString; SpaceStr: SystemString): SystemString;
begin
  Result := umlDeleteLastStr(aStr, SpaceStr).Text;
end;

function GetIndexStrCount(aStr: SystemString; SpaceStr: SystemString): Integer;
begin
  Result := umlGetIndexStrCount(aStr, SpaceStr);
end;

function GetIndexStr(aStr: SystemString; SpaceStr: SystemString; index: Integer): SystemString;
begin
  Result := umlGetIndexStr(aStr, SpaceStr, index).Text;
end;

function IncMilliSecond2DateTime(const AValue: TDateTime; const ANumberOfMilliSeconds: Int64): TDateTime;
begin
  Result := DateUtils.IncMilliSecond(AValue, ANumberOfMilliSeconds);
end;

function LongDateToStr(const AValue: TDateTime): SystemString;
{$IFDEF FPC}
var
  r: AnsiString;
begin
  DateTimeToString(r, 'yyyy-MM-dd', AValue);
  Result := r;
end;
{$ELSE}


var
  r: string;
begin
  DateTimeToString(r, 'yyyy-MM-dd', AValue);
  Result := r;
end;
{$ENDIF}


function LongTimeToStr(const AValue: TDateTime): SystemString;
{$IFDEF FPC}
var
  r: AnsiString;
begin
  DateTimeToString(r, 'hh:nn:ss', AValue);
  Result := r;
end;
{$ELSE}


var
  r: string;
begin
  DateTimeToString(r, 'hh:nn:ss', AValue);
  Result := r;
end;
{$ENDIF}


function StrToLongDateTime(const aStr: SystemString): TDateTime;
var
  FSetting: TFormatSettings;
begin
  FSetting := FormatSettings;
  FSetting.ShortDateFormat := 'yyyy-MM-dd';
  FSetting.DateSeparator := '-';
  FSetting.TimeSeparator := ':';
  FSetting.LongTimeFormat := 'hh:mm:ss';
  Result := StrToDateTime(aStr, FSetting);
end;

function __GetDMAsString(key: SystemString; DM: TNumberModule): SystemString;
begin
  if key = '' then
      Result := NMVarToStr(DM.CurrentValue)
  else if SameText(key, 'Value') then
      Result := NMVarToStr(DM.CurrentValue)
  else if SameText(key, 'Origin') then
      Result := NMVarToStr(DM.OriginValue)
  else if SameText(key, 'Name') then
      Result := DM.Name
  else if SameText(key, 'Symbol') then
      Result := DM.SymbolName
  else if SameText(key, 'Description') then
      Result := DM.Description
  else if SameText(key, 'Detail') then
      Result := DM.DetailDescription
  else
      Result := NMVarToStr(DM.CurrentValue);
end;

procedure TContextInterfaceDataEngine.TaskFinishEvent(Sender: TTaskBase);
begin
  if (not Sender.Silence) and (Assigned(FOnTaskFinish)) then
      FOnTaskFinish(Self, Sender);
end;

procedure TContextInterfaceDataEngine.TaskUnFinishEvent(Sender: TTaskBase);
begin
  if (not Sender.Silence) and (Assigned(FOnTaskUnFinish)) then
      FOnTaskUnFinish(Self, Sender);
end;

procedure TContextInterfaceDataEngine.TaskOpenEvent(Sender: TTaskBase);
begin
  if (not Sender.Silence) and (Assigned(FOnTaskOpen)) then
      FOnTaskOpen(Self, Sender);
end;

procedure TContextInterfaceDataEngine.TaskCloseEvent(Sender: TTaskBase);
begin
  if (not Sender.Silence) and (Assigned(FOnTaskClose)) then
      FOnTaskClose(Self, Sender);
end;

procedure TContextInterfaceDataEngine.SetCurrentTask(const Value: TTaskBase);
begin
  FCurrentTask := Value;
  if Assigned(FOnCurrentTask) then
      FOnCurrentTask(Self, Value);
end;

constructor TContextInterfaceDataEngine.Create(GamePackage: TCore_Stream);

  procedure _InitNode(n: TContextEngineNodeBase);
  var
    i: Integer;
  begin
    n.Data := Self;
    for i := 0 to n.Count - 1 do
        _InitNode(n.Items[i]);
  end;

  procedure _InitTask(t: TTaskBase);
  var
    i: Integer;
  begin
    t.OnFinish := TaskFinishEvent;
    t.OnUnFinish := TaskUnFinishEvent;
    t.OnOpen := TaskOpenEvent;
    t.OnClose := TaskCloseEvent;
    t.Data := Self;
    for i := 0 to t.Count - 1 do
        _InitTask(t.Items[i]);
  end;

var
  df: TDFE;
  ASize: Integer;
  NodeData, TaskStream, NumStream, ResFileStream, ms: TMS64;
  ZDecompStream: TDecompressionStream;
begin
  inherited Create;

  FOriginPackageMD5 := umlStreamMD5(GamePackage);

  GamePackage.Position := 0;
  GamePackage.ReadBuffer(ASize, C_Integer_Size);

  ZDecompStream := TDecompressionStream.Create(GamePackage);
  ms := TMS64.Create;
  ms.CopyFrom(ZDecompStream, ASize);
  DisposeObject(ZDecompStream);

  df := TDFE.Create;
  ms.Position := 0;
  df.DecodeFrom(ms);
  DisposeObject(ms);
  ms := nil;

  NodeData := TMS64.Create;
  TaskStream := TMS64.Create;
  NumStream := TMS64.Create;
  ResFileStream := TMS64.Create;

  df.Reader.ReadStream(NodeData);
  df.Reader.ReadStream(TaskStream);
  df.Reader.ReadStream(NumStream);
  df.Reader.ReadStream(ResFileStream);

  FTitle := df.Reader.ReadString;
  FStateFilePrefix := df.Reader.ReadString;
  FAuthor := df.Reader.ReadString;
  FWeb := df.Reader.ReadString;
  FWelcomeInfo := TCore_StringList.Create;
  df.Reader.ReadStrings(FWelcomeInfo);

  DisposeObject(df);

  // load node
  NodeData.Position := 0;
  FRootNode := BuildNodeContextFromCompiledStream(NodeData);
  _InitNode(FRootNode);

  // load task
  TaskStream.Position := 0;
  FTask := BuildTaskFromCompiledStream(TaskStream);
  _InitTask(FTask);
  FCurrentTask := nil;

  // load number module
  NumStream.Position := 0;
  FNumber := TNumberModuleList.Create;
  FNumber.LoadFromStream(NumStream);

  // load resource file
  FResFileEngine := TObjectDataManager.CreateAsStream(ResFileStream, '', 0, True, False, True);
  FResFileList := TObjectDataHashItem.Create(FResFileEngine, FResFileEngine.GetPathFieldPos('/'));

  // dispose temp class
  DisposeObject(NodeData);
  DisposeObject(TaskStream);
  DisposeObject(NumStream);

  // init global
  FConfigure := TSectionTextData.Create;
  FConfigure.AutoUpdateDefaultValue := False;
  FInteractiveText := '';
  FInteractive := nil;
  FInteractiveSubList := TCore_ListForObj.Create;
  FInteractiveStates := TCore_ListForObj.Create;
  FPushStateList := TCore_ListForObj.Create;
  FLoadedCompleted := False;
  FCanSavedState := True;
  FNumberChangedTimeInfo := True;
  FTaskOpenInfo := True;
  FTaskFinishInfo := True;
  FDebugEnabled := False;
  FGameSpeed := 1.0;

  FOnShowTask := nil;
  FOnSetHeader := nil;
  FOnPostTextInfo := nil;
  FOnPostObjectTextInfo := nil;
  FOnPostHighlightText := nil;
  FOnPostObjectHighlightText := nil;
  FOnPostImage := nil;
  FOnPostObjectImage := nil;
  FOnPostVideo := nil;
  FOnExtCommand := nil;
  FOnClearHighlightText := nil;
  FOnClearImage := nil;
  FOnUpdate := nil;
  FOnClear := nil;
  FOnOpenNumber := nil;
  FOnCloseNumber := nil;
  FOnTaskFinish := nil;
  FOnTaskUnFinish := nil;
  FOnTaskOpen := nil;
  FOnTaskClose := nil;
  FOnCurrentTask := nil;
  FOnAllStateUpdate := nil;

  FOnQuit := nil;
end;

destructor TContextInterfaceDataEngine.Destroy;
var
  i: Integer;
begin
  DisposeObject(FWelcomeInfo);
  DisposeObject(FNumber);
  DisposeObject(FTask);
  DisposeObject(FRootNode);
  DisposeObject(FConfigure);
  DisposeObject(FInteractiveSubList);
  DisposeObject(FInteractiveStates);

  DisposeObject(FResFileList);
  DisposeObject(FResFileEngine);

  for i := 0 to FPushStateList.Count - 1 do
      DisposeObject(FPushStateList[i]);

  DisposeObject(FPushStateList);

  inherited Destroy;
end;

procedure TContextInterfaceDataEngine.Install;
begin
  FRootNode.FullInstall;
  FTask.FullInstall;
  FNumber.FullInstall;
end;

procedure TContextInterfaceDataEngine.Loaded;
begin
  FRootNode.FullLoaded;
  FTask.FullLoaded;
  FNumber.FullLoaded;
  FLoadedCompleted := True;
  Click(FRootNode.ROOT);
end;

procedure TContextInterfaceDataEngine.Loaded(StateFile: SystemString);
begin
  FRootNode.FullLoaded;
  FTask.FullLoaded;
  FNumber.FullLoaded;
  FLoadedCompleted := True;
  LoadFromFile(StateFile);
end;

procedure TContextInterfaceDataEngine.Progress(deltaTime: Double);
begin
  if not FLoadedCompleted then
      Exit;

  FRootNode.Progress(deltaTime);
  FTask.Progress(deltaTime);
end;

function TContextInterfaceDataEngine.TaskCanDisplay(t: TTaskBase): Boolean;
begin
  Result := (t.IsOpened) and (t.Visible);
end;

procedure TContextInterfaceDataEngine.GetOpenNumber(output: TCore_ListForObj);
var
  i: Integer;
  L: TCore_ListForObj;
  n: TNumberModule;
begin
  L := TCore_ListForObj.Create;
  FNumber.List.GetAsList(L);
  for i := 0 to L.Count - 1 do
    begin
      n := L[i] as TNumberModule;
      if FConfigure.GetDefaultValue('Number', n.Name, False) = True then
          output.Add(n);
    end;
  DisposeObject(L);
end;

function TContextInterfaceDataEngine.NumberCanPostInfo(nm: TNumberModule): Boolean;
begin
  Result := FConfigure.GetDefaultValue('CanPostInfo_Number', nm.Name, False);
end;

function TContextInterfaceDataEngine.NumberIsOpen(nm: TNumberModule): Boolean;
begin
  Result := FConfigure.GetDefaultValue('Number', nm.Name, False);
end;

procedure TContextInterfaceDataEngine.OpenNumber(nm: TNumberModule; ChangeTimePostInfo: Boolean);
var
  DoEvent: Boolean;
begin
  DoEvent := (Assigned(FOnOpenNumber)) and (FConfigure.GetDefaultValue('Number', nm.Name, False) = False);
  FConfigure.Hit['Number', nm.Name] := True;
  FConfigure.Hit['CanPostInfo_Number', nm.Name] := ChangeTimePostInfo;
  if DoEvent then
      FOnOpenNumber(Self, nm, ChangeTimePostInfo);
end;

procedure TContextInterfaceDataEngine.CloseNumber(nm: TNumberModule);
var
  DoEvent: Boolean;
begin
  DoEvent := (Assigned(FOnCloseNumber)) and (FConfigure.GetDefaultValue('Number', nm.Name, False) = True);

  FConfigure.VariantList['Number'].Delete(nm.Name);
  FConfigure.VariantList['CanPostInfo_Number'].Delete(nm.Name);

  if DoEvent then
      FOnCloseNumber(Self, nm);
end;

procedure TContextInterfaceDataEngine.GetOpenedNumberList(output: TCore_Strings);
var
  i: Integer;
  vl: THashVariantList;
begin
  vl := FConfigure.VariantList['Number'];
  vl.GetNameList(output);
  i := 0;
  while i < output.Count do
    begin
      if vl.GetDefaultValue(output[i], False) <> True then
          output.Delete(i)
      else
          inc(i);
    end;
end;

function TContextInterfaceDataEngine.GetOpenedNumberCounter: Integer;
var
  i: Integer;
  L: TCore_ListForObj;
  n: TNumberModule;
begin
  Result := 0;
  L := TCore_ListForObj.Create;
  FNumber.List.GetAsList(L);
  for i := 0 to L.Count - 1 do
    begin
      n := L[i] as TNumberModule;
      if FConfigure.GetDefaultValue('Number', n.Name, False) = True then
          inc(Result);
    end;
  DisposeObject(L);
end;

procedure TContextInterfaceDataEngine.CloseAllNumber;
begin
  FConfigure.Clear;
  if Assigned(FOnCloseNumber) then
      FOnCloseNumber(Self, nil);
end;

procedure TContextInterfaceDataEngine.ShowTask(t: TTaskBase);
begin
  if Assigned(FOnShowTask) then
      FOnShowTask(Self, t);
end;

procedure TContextInterfaceDataEngine.SetFeelEnviroments;
var
  v: TContextFeelEnviroments;
  i: Integer;
  L: TCore_ListForObj;
  n: TContextEngineNodeBase;
begin
  v := [cfePrimaryState];
  if CanSavedState then
      v := v + [cfgSystemMenu];

  L := TCore_ListForObj.Create;
  FInteractive.GetInteractiveSubNodeList(L);
  i := 0;
  while i < L.Count do
    begin
      n := L[i] as TContextEngineNodeBase;
      if n is TContextEngineInteractiveSubNode then
        begin
          if (not TContextEngineInteractiveSubNode(n).Visible) and
            (not TContextEngineInteractiveSubNode(n).NoVisibleTimeCanShowEffect) then
              L.Delete(i)
          else
              inc(i);
        end
      else if n is TContextEngineInteractivePopupBackNode then
        begin
          if not TContextEngineInteractivePopupBackNode(n).Visible then
              L.Delete(i)
          else
              inc(i);
        end
      else
          L.Delete(i);
    end;
  if L.Count > 0 then
      v := v + [cfgInteractiveButton];
  DisposeObject(L);

  if GetOpenedNumberCounter > 0 then
      v := v + [cfgNumberState];

  if Assigned(FOnUpdateFeelEnvir) then
      FOnUpdateFeelEnvir(Self, v);
end;

procedure TContextInterfaceDataEngine.SetDefaultFeelEnviroments;
begin
  if Assigned(FOnUpdateFeelEnvir) then
      FOnUpdateFeelEnvir(Self, AllContextFeelEnviroments);
end;

procedure TContextInterfaceDataEngine.SetCustomEnviroments(APrimaryState, AInteractiveButton, ANumberState, ASystemMenu: Boolean);
var
  v: TContextFeelEnviroments;
begin
  v := [];
  if APrimaryState then
      v := v + [cfePrimaryState];

  if AInteractiveButton then
      v := v + [cfgInteractiveButton];

  if ANumberState then
      v := v + [cfgNumberState];

  if ASystemMenu then
      v := v + [cfgSystemMenu];

  if Assigned(FOnUpdateFeelEnvir) then
      FOnUpdateFeelEnvir(Self, v);
end;

procedure TContextInterfaceDataEngine.Clear;
begin
  if Assigned(FOnClear) then
      FOnClear(Self);
end;

procedure TContextInterfaceDataEngine.SetHeaderInfo(const Textinfo: SystemString);
begin
  if Assigned(FOnSetHeader) then
      FOnSetHeader(Self, Textinfo);
end;

procedure TContextInterfaceDataEngine.DisableSaveState;
begin
  FCanSavedState := False;
end;

procedure TContextInterfaceDataEngine.EnabledSaveState;
begin
  FCanSavedState := True;
end;

procedure TContextInterfaceDataEngine.PushState;
var
  DataFrame: TDFE;
begin
  if not FCanSavedState then
      Exit;
  DataFrame := TDFE.Create;
  SaveState(DataFrame);
  DataFrame.Reader.index := 0;
  FPushStateList.Add(DataFrame);
end;

procedure TContextInterfaceDataEngine.PopState;
var
  DataFrame: TDFE;
begin
  if not FCanSavedState then
      Exit;
  if FPushStateList.Count > 0 then
    begin
      DataFrame := TDFE(FPushStateList[FPushStateList.Count - 1]);
      DataFrame.Reader.index := 0;
      LoadState(DataFrame);
      DisposeObject(DataFrame);
      FPushStateList.Delete(FPushStateList.Count - 1);
      if Assigned(FOnAllStateUpdate) then
          FOnAllStateUpdate(Self);
    end;
end;

procedure TContextInterfaceDataEngine.Quit;
begin
  if Assigned(FOnQuit) then
      FOnQuit(Self);
end;

procedure TContextInterfaceDataEngine.NodeJump(Path: SystemString);
var
  n: TContextEngineNodeBase;
  i: Integer;
begin
  if FRootNode = nil then
      Exit;
  n := FRootNode.FromPath(Path);
  if (n is TContextEngineInteractiveNode) then
    begin
      if FInteractive <> nil then
          FInteractive.OutHere;
      FInteractive := n as TContextEngineInteractiveNode;
      FInteractiveSubList.Clear;
      FInteractive.GetInteractiveSubNodeList(FInteractiveSubList);

      FRootNode.ResetAcceptProgressState(False);
      FInteractive.AcceptProgress := True;
      i := 0;
      while i < FInteractiveSubList.Count do
        begin
          n := FInteractiveSubList[i] as TContextEngineNodeBase;
          n.AcceptProgress := True;
          if n is TContextEngineInteractiveSubNode then
            begin
              if (not TContextEngineInteractiveSubNode(n).Visible) and
                (not TContextEngineInteractiveSubNode(n).NoVisibleTimeCanShowEffect) then
                  FInteractiveSubList.Delete(i)
              else
                begin
                  inc(i);
                end;
            end
          else if n is TContextEngineInteractivePopupBackNode then
            begin
              if (not CanPopupBack) or (not TContextEngineInteractivePopupBackNode(n).Visible) then
                  FInteractiveSubList.Delete(i)
              else
                begin
                  inc(i);
                end;
            end
          else
              FInteractiveSubList.Delete(i);
        end;

      FInteractive.InHere;

      if (FInteractive.ActiveOriginTextIndex >= 0)
        and (FInteractive.ActiveOriginTextIndex < FInteractive.OriginTextTable.Count) then
          FInteractive.OriginText.Assign(TCore_Strings(FInteractive.OriginTextTable[FInteractive.ActiveOriginTextIndex]));

      FInteractiveText := Macro(FInteractive.OriginText.Text);

      if Assigned(FOnUpdate) then
          FOnUpdate(Self);
    end
  else
      error('Interactive Illegal');
end;

procedure TContextInterfaceDataEngine.PopupJump(Path: SystemString);
begin
  if FInteractiveStates <> nil then
      FInteractiveStates.Add(FInteractive);
  NodeJump(Path);
end;

function TContextInterfaceDataEngine.PopupBack: TContextEngineInteractiveNode;
begin
  Result := InternalPopupBack;
  if Result <> nil then
      NodeJump(Result.Path);
end;

function TContextInterfaceDataEngine.InternalPopupBack: TContextEngineInteractiveNode;
var
  n: TContextEngineInteractiveNode;
begin
  Result := nil;
  if FInteractiveStates.Count > 0 then
    begin
      n := FInteractiveStates[FInteractiveStates.Count - 1] as TContextEngineInteractiveNode;
      FInteractiveStates.Delete(FInteractiveStates.Count - 1);
      Result := n;
    end
  else
      error('Illegal Popup back');
end;

function TContextInterfaceDataEngine.CanPopupBack: Boolean;
begin
  Result := FInteractiveStates.Count > 0;
end;

procedure TContextInterfaceDataEngine.Click(n: TContextEngineNodeBase);
begin
  InternalClick(n, True);
end;

procedure TContextInterfaceDataEngine.InternalClick(n: TContextEngineNodeBase; TriggerOnJump: Boolean);
var
  jn: TContextEngineInteractiveNode;
begin
  if (n is TContextEngineNodeRoot) then
    begin
      n.ClickCounter := n.ClickCounter + 1;
      NodeJump(TContextEngineNodeRoot(n).EntryInteractiveNode);
    end
  else if (n is TContextEngineInteractiveSubNode) then
    begin
      with TContextEngineInteractiveSubNode(n) do
        begin
          if GetOwnerInteractiveNode.PrintTriggerInfo then
              PostTextInfo(Text);

          if TriggerOnJump then
              jn := DoJumpInteractiveNode
          else
              jn := GetJumpInteractiveNode;

          if jn <> nil then
            begin
              n.ClickCounter := n.ClickCounter + 1;
              if UsesPopupJump then
                  PopupJump(jn.Path)
              else
                  NodeJump(jn.Path);
            end
          else
              error('Illegal jump');
        end;
    end
  else if (n is TContextEngineInteractivePopupBackNode) then
    begin
      jn := InternalPopupBack;
      if jn <> nil then
        begin
          if TContextEngineInteractivePopupBackNode(n).GetOwnerInteractiveNode.PrintTriggerInfo then
              PostTextInfo(TContextEngineInteractivePopupBackNode(n).Text);

          n.ClickCounter := n.ClickCounter + 1;
          TContextEngineInteractivePopupBackNode(n).DoPopupBack(jn);
          NodeJump(jn.Path);
        end;
    end;
end;

procedure TContextInterfaceDataEngine.Update;
var
  n: TContextEngineNodeBase;
  i: Integer;
begin
  FInteractiveSubList.Clear;
  FInteractive.GetInteractiveSubNodeList(FInteractiveSubList);

  FRootNode.ResetAcceptProgressState(False);
  FInteractive.AcceptProgress := True;
  i := 0;
  while i < FInteractiveSubList.Count do
    begin
      n := FInteractiveSubList[i] as TContextEngineNodeBase;
      n.AcceptProgress := True;
      if n is TContextEngineInteractiveSubNode then
        begin
          if (not TContextEngineInteractiveSubNode(n).Visible) and
            (not TContextEngineInteractiveSubNode(n).NoVisibleTimeCanShowEffect) then
              FInteractiveSubList.Delete(i)
          else
            begin
              inc(i);
            end;
        end
      else if n is TContextEngineInteractivePopupBackNode then
        begin
          if (not CanPopupBack) or (not TContextEngineInteractivePopupBackNode(n).Visible) then
              FInteractiveSubList.Delete(i)
          else
            begin
              inc(i);
            end;
        end
      else
          FInteractiveSubList.Delete(i);
    end;

  if (FInteractive.ActiveOriginTextIndex >= 0)
    and (FInteractive.ActiveOriginTextIndex < FInteractive.OriginTextTable.Count) then
      FInteractive.OriginText.Assign(TCore_Strings(FInteractive.OriginTextTable[FInteractive.ActiveOriginTextIndex]));

  FInteractiveText := Macro(FInteractive.OriginText.Text);

  if Assigned(FOnUpdate) then
      FOnUpdate(Self);
end;

function TContextInterfaceDataEngine.Macro(s: SystemString): SystemString;
begin
  if s <> '' then
{$IFDEF FPC}
    Number.ManualMacro(s, '<', '>', '.', @__GetDMAsString, Result)
{$ELSE}
    Number.ManualMacro(s, '<', '>', '.', __GetDMAsString, Result)
{$ENDIF}
  else
      Result := '';
end;

function TContextInterfaceDataEngine.NodeIsActive(n: TContextEngineNodeBase): Boolean;
begin
  Result := n.AcceptProgress;
end;

function TContextInterfaceDataEngine.GetTaskStateInformation(t: TTaskBase): SystemString;
begin
  if t is TTaskForTimeClock then
      t.StateInformation := Format('%d%%', [t.PercentageProgress])
  else
      t.StateInformation := '';
  Result := Macro(t.StateInformation);
end;

function TContextInterfaceDataEngine.GetClickInteractiveNode(n: TContextEngineNodeBase): TContextEngineInteractiveNode;
var
  jn: TContextEngineInteractiveNode;
begin
  Result := nil;
  if (n is TContextEngineNodeRoot) then
    begin
      Result := n.ROOT.FromPath(TContextEngineNodeRoot(n).EntryInteractiveNode) as TContextEngineInteractiveNode;
    end
  else if (n is TContextEngineInteractiveSubNode) then
    begin
      with TContextEngineInteractiveSubNode(n) do
        begin
          jn := GetJumpInteractiveNode;
          if jn <> nil then
            begin
              Result := jn;
            end
          else
              error('Illegal jump');
        end;
    end
  else if (n is TContextEngineInteractivePopupBackNode) then
    begin
      if FInteractiveStates.Count > 0 then
          Result := FInteractiveStates[FInteractiveStates.Count - 1] as TContextEngineInteractiveNode;
    end;
end;

procedure TContextInterfaceDataEngine.GetTaskFlags(Flags: TCore_Strings);
  function _ExistsFlag(n: SystemString): Boolean;
  var
    i: Integer;
  begin
    Result := True;
    for i := 0 to Flags.Count - 1 do
      if SameText(n, Flags[i]) then
          Exit;
    Result := False;
  end;
  procedure _Exec(t: TTaskBase);
  var
    i: Integer;
  begin
    if TaskCanDisplay(t) then
      begin
        if not _ExistsFlag(umlTrimSpace(t.flag).Text) then
            Flags.Add(umlTrimSpace(t.flag).Text);
      end;
    for i := 0 to t.Count - 1 do
        _Exec(t[i]);
  end;

begin
  _Exec(FTask);
end;

procedure TContextInterfaceDataEngine.error(const s: SystemString);
begin
  DoStatus('error: "%s"', [s]);
end;

procedure TContextInterfaceDataEngine.PostTextInfo(const Textinfo: SystemString);
begin
  if Assigned(FOnPostTextInfo) then
      FOnPostTextInfo(Self, Textinfo);
end;

procedure TContextInterfaceDataEngine.PostObjectTextInfo(Obj: TCore_Object; const Textinfo: SystemString);
begin
  if Assigned(FOnPostObjectTextInfo) then
      FOnPostObjectTextInfo(Self, Obj, Textinfo);
end;

procedure TContextInterfaceDataEngine.PostHighlightText(LeftTextinfo, ClickText, RightTextInfo: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  if Assigned(FOnPostHighlightText) then
      FOnPostHighlightText(Self, LeftTextinfo, ClickText, RightTextInfo, DynamicLine, UserData, ClickNotify);
end;

procedure TContextInterfaceDataEngine.PostObjectHighlightText(Obj: TCore_Object; LeftTextinfo, ClickText, RightTextInfo: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  if Assigned(FOnPostObjectHighlightText) then
      FOnPostObjectHighlightText(Self, Obj, LeftTextinfo, ClickText, RightTextInfo, DynamicLine, UserData, ClickNotify);
end;

procedure TContextInterfaceDataEngine.PostImage(TopText, ImageFileName, BottomText: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  if Assigned(FOnPostImage) then
      FOnPostImage(Self, TopText, ImageFileName, BottomText, DynamicLine, UserData, ClickNotify);
end;

procedure TContextInterfaceDataEngine.PostObjectImage(Obj: TCore_Object; TopText, ImageFileName, BottomText: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  if Assigned(FOnPostObjectImage) then
      FOnPostObjectImage(Self, Obj, TopText, ImageFileName, BottomText, DynamicLine, UserData, ClickNotify);
end;

procedure TContextInterfaceDataEngine.PostVideo(TopText, VideoFileName, BottomText: SystemString; DynamicLine: Boolean; UserData: Variant; ClickNotify: TClickNotify);
begin
  if Assigned(FOnPostVideo) then
      FOnPostVideo(Self, TopText, VideoFileName, BottomText, DynamicLine, UserData, ClickNotify);
end;

procedure TContextInterfaceDataEngine.PostBubbleMedia(const Textinfo, MediaFileName: SystemString; IsVideo, Fullscreen: Boolean);
begin
  if Assigned(FOnPostBubbleMedia) then
    FOnPostBubbleMedia(Self, Textinfo, MediaFileName, IsVideo, Fullscreen);
end;

procedure TContextInterfaceDataEngine.ExtCommand(const Cmd, Arg: SystemString);
begin
  if Assigned(FOnExtCommand) then
    FOnExtCommand(Self, Cmd, Arg);
end;

procedure TContextInterfaceDataEngine.PlaySound(const Name: SystemString);
begin
  ExtCommand('sound', Name);
end;

procedure TContextInterfaceDataEngine.PlayMusic(const Name: SystemString);
begin
  ExtCommand('bgm', Name);
end;

procedure TContextInterfaceDataEngine.StopMusic;
begin
  ExtCommand('bgm', '');
end;

procedure TContextInterfaceDataEngine.OpenMenu(const MenuID: SystemString);
begin
  ExtCommand('menu', MenuID);
end;

procedure TContextInterfaceDataEngine.CloseMenu;
begin
  ExtCommand('menu', '');
end;

procedure TContextInterfaceDataEngine.StartBattle(const BattleID: SystemString);
begin
  ExtCommand('battle', BattleID);
end;

procedure TContextInterfaceDataEngine.ClearHighlightText;
begin
  if Assigned(FOnClearHighlightText) then
      FOnClearHighlightText(Self);
end;

procedure TContextInterfaceDataEngine.ClearImage;
begin
  if Assigned(FOnClearImage) then
      FOnClearImage(Self);
end;

procedure TContextInterfaceDataEngine.ClearHighlightTextAndImage;
begin
  ClearHighlightText;
  ClearImage;
end;

function TContextInterfaceDataEngine.ExistsResourceStream(fn: SystemString): Boolean;
begin
  Result := FResFileList.Exists(fn);
end;

function TContextInterfaceDataEngine.GetResourceStream(fn: SystemString): TCore_Stream;
var
  p: PHashItemData;
begin
  p := FResFileList[fn];
  if p <> nil then
      Result := p^.stream
  else
      Result := nil;
end;

procedure TContextInterfaceDataEngine.SaveState(DataFrame: TDFE);
var
  ms: TMS64;
  i: Integer;
begin
  ms := TMS64.Create;

  SaveNodeContextState(ms, FRootNode);
  DataFrame.WriteStream(ms);
  ms.Clear;

  SaveTaskState(FTask, ms);
  DataFrame.WriteStream(ms);
  ms.Clear;

  FNumber.SaveToStream(ms);
  DataFrame.WriteStream(ms);
  ms.Clear;

  FConfigure.SaveToStream(ms);
  DataFrame.WriteStream(ms);
  ms.Clear;

  DataFrame.WriteString(FInteractiveText);
  DataFrame.WriteString(FInteractive.Path);
  DataFrame.WriteString(FTitle);

  DataFrame.WriteBool(FNumberChangedTimeInfo);

  DataFrame.WriteInteger(FInteractiveStates.Count);
  for i := 0 to FInteractiveStates.Count - 1 do
      DataFrame.WriteString((FInteractiveStates[i] as TContextEngineNodeBase).Path);

  DataFrame.WriteBool(FTaskOpenInfo);
  DataFrame.WriteBool(FTaskFinishInfo);
  DataFrame.WriteBool(FDebugEnabled);

  if FCurrentTask <> nil then
      DataFrame.WriteInteger(FCurrentTask.ID)
  else
      DataFrame.WriteInteger(-1);

  DataFrame.WriteDouble(FGameSpeed);

  DisposeObject(ms);
end;

procedure TContextInterfaceDataEngine.LoadState(DataFrame: TDFE);
var
  ms: TMS64;
  i, cnt: Integer;
  task_ID: Integer;
begin
  ms := TMS64.Create;

  ms.Clear;
  DataFrame.Reader.ReadStream(ms);
  LoadNodeContextState(ms, FRootNode);

  ms.Clear;
  DataFrame.Reader.ReadStream(ms);
  LoadTaskState(FTask, ms);

  ms.Clear;
  DataFrame.Reader.ReadStream(ms);
  FNumber.LoadFromStream(ms);

  ms.Clear;
  FConfigure.Clear;
  DataFrame.Reader.ReadStream(ms);
  FConfigure.LoadFromStream(ms);

  FInteractiveText := DataFrame.Reader.ReadString;
  FInteractive := FRootNode.FromPath(DataFrame.Reader.ReadString) as TContextEngineInteractiveNode;
  FTitle := DataFrame.Reader.ReadString;

  FNumberChangedTimeInfo := DataFrame.Reader.ReadBool;

  FInteractiveStates.Clear;
  cnt := DataFrame.Reader.ReadInteger;
  for i := 0 to cnt - 1 do
      FInteractiveStates.Add(FRootNode.FromPath(DataFrame.Reader.ReadString));

  FTaskOpenInfo := DataFrame.Reader.ReadBool;
  FTaskFinishInfo := DataFrame.Reader.ReadBool;
  FDebugEnabled := DataFrame.Reader.ReadBool;

  task_ID := DataFrame.Reader.ReadInteger;

  if task_ID >= 0 then
      CurrentTask := Task.FindID(task_ID)
  else
      CurrentTask := nil;

  FGameSpeed := DataFrame.Reader.ReadDouble;

  DisposeObject(ms);
end;

procedure TContextInterfaceDataEngine.SaveToStream(stream: TCore_Stream);
var
  ms: TMS64;
  DataFrame: TDFE;
  ZCompStream: TCompressionStream;
  ASize: Integer;
begin
  if not FCanSavedState then
      Exit;
  DataFrame := TDFE.Create;
  SaveState(DataFrame);

  ms := TMS64.Create;
  DataFrame.EncodeTo(ms);
  ASize := ms.Size;
  stream.WriteBuffer(ASize, C_Integer_Size);
  ZCompStream := TCompressionStream.Create(stream);
  ms.Position := 0;
  ZCompStream.CopyFrom(ms, ms.Size);
  DisposeObject(ZCompStream);
  DisposeObject(ms);
  stream.Position := 0;

  DisposeObject(DataFrame);
end;

procedure TContextInterfaceDataEngine.LoadFromStream(stream: TCore_Stream);
var
  DataFrame: TDFE;
  ASize: Integer;
  ms: TMS64;
  ZDecompStream: TDecompressionStream;
begin
  inherited Create;

  stream.Position := 0;
  stream.ReadBuffer(ASize, C_Integer_Size);

  ZDecompStream := TDecompressionStream.Create(stream);
  ms := TMS64.Create;
  ms.CopyFrom(ZDecompStream, ASize);
  DisposeObject(ZDecompStream);

  DataFrame := TDFE.Create;
  ms.Position := 0;
  DataFrame.DecodeFrom(ms);
  DisposeObject(ms);
  ms := nil;

  LoadState(DataFrame);

  DisposeObject(DataFrame);
end;

procedure TContextInterfaceDataEngine.SaveToFile(n: SystemString);
var
  ms: TMS64;
begin
  if not FCanSavedState then
      Exit;
  ms := TMS64.Create;
  SaveToStream(ms);
  ms.SaveToFile(umlCombineFileName(DefaultDocumentPath, Format('%s%s.State', [FStateFilePrefix, n])));
  DisposeObject(ms);
end;

function TContextInterfaceDataEngine.LoadFromFile(n: SystemString): Boolean;
var
  ms: TMS64;
begin
  ms := TMS64.Create;
  ms.LoadFromFile(umlCombineFileName(DefaultDocumentPath, Format('%s%s.State', [FStateFilePrefix, n])));
  ms.Position := 0;
  LoadFromStream(ms);
  DisposeObject(ms);
  Result := True;
end;

function TContextInterfaceDataEngine.CanLoadFile(n: SystemString): Boolean;
begin
  Result := umlFileExists(umlCombineFileName(DefaultDocumentPath, Format('%s%s.State', [FStateFilePrefix, n])));
end;

function TContextInterfaceDataEngine.GetCanLoadFileTime(n: SystemString): TDateTime;
begin
  Result := umlGetFileTime(umlCombineFileName(DefaultDocumentPath, Format('%s%s.State', [FStateFilePrefix, n])));
end;

class function TContextInterfaceDataEngine.OpenModule(FileName: SystemString): TContextInterfaceDataEngine;
var
  fs: TMS64;
begin
  if umlFileExists(FileName) then
    begin
      fs := TMS64.Create;
      fs.LoadFromFile(FileName);
      fs.Position := 0;
      try
          Result := TContextInterfaceDataEngine.Create(fs);
      except
          Result := nil;
      end;
      DisposeObject(fs);
    end
  else
      Result := nil;
end;

class function TContextInterfaceDataEngine.OpenModule(stream: TCore_Stream): TContextInterfaceDataEngine;
begin
  Result := TContextInterfaceDataEngine.Create(stream);
end;

initialization

DefaultDocumentPath := umlCurrentPath;

end.
