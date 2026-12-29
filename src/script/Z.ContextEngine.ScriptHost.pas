{ ****************************************************************************** }
{ * Z.PascalScript host adapter for Z.ContextEngine                          * }
{ *                                                                          * }
{ * Hosts legacy TextGame node/task/number scripts on Z.PascalScript:        * }
{ *   - registers the script-visible API (TContextGameHost, node/task/number * }
{ *     wrappers, engine wrapper, helper functions) on every script engine;  * }
{ *   - rewrites and compiles every script found in a v2 project;            * }
{ *   - attaches shared callback adapters to core objects and dispatches     * }
{ *     trigger callbacks to the owning script unit.                         * }
{ ****************************************************************************** }
unit Z.ContextEngine.ScriptHost;

{$mode delphi}{$H+}

interface

uses SysUtils, Classes, Variants,
  Z.Core, Z.ListEngine, Z.PascalStrings, Z.UPascalStrings, Z.Parsing,
  Z.PascalScript.Native, Z.PascalScript.Engine, Z.PascalScript.Runtime,
  Z.ContextEngine.Callback,
  Z.ContextEngine.Node, Z.ContextEngine.InteractiveNode,
  Z.ContextEngine.Task, Z.ContextEngine.NM_LIB, Z.ContextEngine.Interface_LIB,
  Z.ContextEngine.V2, Z.ContextEngine.ScriptRewriter;

type
  TContextScriptRuntime = class;

  { Script-visible `Game` object.  All script units receive the same proxy for
    their project; it resolves NM_/T_/Node_ symbols to live core objects. }
  TContextGameHost = class
  private
    FRuntime: TContextScriptRuntime;
  public
    constructor Create(ART: TContextScriptRuntime);
    function GetEngine: TContextInterfaceDataEngine;
    function NM(const AName: string): TNumberModule;
    function Task(const AName: string): TTaskBase;
    function Node(const ASymbol: string): TContextEngineNodeBase;
  end;

  TContextScriptKind = (cskNode, cskTask, cskNumber);

  TCompiledScript = class
  public
    Name: string;
    Kind: TContextScriptKind;
    Target: TObject;
    OriginalSource: string;
    RewrittenSource: string;
    RewriteNotes: string;
    Engine: TZPascalScriptEngine;
    LoadOk: Boolean;
    LoadError: string;
    Busy: Boolean;
    destructor Destroy; override;
    function HasProc(const AProc: string): Boolean;
  end;

  TContextScriptUnitProvider = class
  private
    FNames: TStringList;   // lowercase unit names
    FSources: TStringList; // rewritten sources
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    procedure AddUnit(const AName, ASource: string);
    function FindUnit(const AUnitName: string): Integer;
    function ResolveUnit(const AUnitName: string; out AFileName: string): Boolean;
    function ReadUnitText(const AUnitName, AFileName: string; AText: TPascalStringList): Boolean;
  end;

  TContextScriptRuntime = class
  private
    FEngine: TContextInterfaceDataEngine;
    FProject: TV2Project;
    FGameHost: TContextGameHost;
    FScripts: TList;          // TCompiledScript
    FTargets: TList;          // TObject parallel to FScripts (scripted targets)
    FNodeSymbols: TStringList; // names parallel to FTaskNames
    FTaskNames: TList;
    FNumberCache: TCore_ListForObj;
    FProvider: TContextScriptUnitProvider;
    FProjectUnits: TStringList;
    FErrors: TStringList;
    FNotes: TStringList;
    FTotalScripts: Integer;
    FCompiledScripts: Integer;
    FExecutedCalls: Integer;
    FRuntimeDepth: Integer;
    class var GActive: TContextScriptRuntime;
    function AddScript(AKind: TContextScriptKind; ATarget: TObject;
      const AName, ASource: string): TCompiledScript;
    procedure BuildLibraries;
    procedure WalkNodeTree(AN: TV2Node; const AP: string);
    procedure WalkTaskTree(AT: TV2Task);
    procedure AttachNode(ANode: TContextEngineNodeBase; AScript: TCompiledScript);
    procedure AttachTask(ATask: TTaskBase; AScript: TCompiledScript);
    procedure AttachNumber(ANM: TNumberModule; AScript: TCompiledScript);
    function FindScriptByTarget(ATarget: TObject): TCompiledScript;
    function ResolveNodeSymbol(const ASymbol: string): TContextEngineNodeBase;
    function ResolveTaskName(const AName: string): TTaskBase;
    procedure AddError(const s: string);
    function CurrentUnitList: TStrings;
  public
    constructor Create(AEngine: TContextInterfaceDataEngine; AProject: TV2Project);
    destructor Destroy; override;
    procedure Build;
    { Executes procedure AEvent of the script attached to ATarget with AArgs.
      Returns True when the procedure exists and ran without error; False when
      the procedure is not defined.  Errors are collected in Errors. }
    function ExecuteOnTarget(ATarget: TObject; const AEvent: string;
      const AArgs: array of Variant; out AResult: Variant): Boolean;
    function ExecuteOnScript(AScript: TCompiledScript; const AEvent: string;
      const AArgs: array of Variant; out AResult: Variant): Boolean;
    function RunEventForCallback(ATarget: TObject; const AEvent: string;
      const AArgs: array of Variant; out AResult: Variant): Boolean;
    property Engine: TContextInterfaceDataEngine read FEngine;
    property Project: TV2Project read FProject;
    property GameHost: TContextGameHost read FGameHost;
    property Scripts: TList read FScripts;
    property Errors: TStringList read FErrors;
    property Notes: TStringList read FNotes;
    property TotalScripts: Integer read FTotalScripts;
    property CompiledScripts: Integer read FCompiledScripts;
    property ExecutedCalls: Integer read FExecutedCalls;
    function Summary: string;
    function NumberCount: Integer;
    function NumberByIndex(AIndex: Integer): TNumberModule;
  end;

{ Shared dispatcher used by unit tests / runners. }
function ActiveContextScriptRuntime: TContextScriptRuntime;
procedure ZPSRegisterContextScriptHost(ARegistry: TZPSHostRegistry);

{ Script-visible Post* callbacks pass a script procedure name as their final
  argument.  While the engine synchronously dispatches OnPostHighlight/Image,
  the runner can take (target, procedure) here and attach it to the posted
  feed line as a real click callback. }
function TakePendingScriptClick(out ATarget: TObject; out AProcName: string): Boolean;

type
  TContextScriptHostHandlers = class
  public
    { global functions }
    function FnHostGame(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnSelfObject(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnUVGet(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnUVSet(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnNMVarToStr(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
        function FnDeleteFirstStr(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnRandomRange(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnIncMilliSecond(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnLongDateToStr(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnLongTimeToStr(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnStrToLongDateTime(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnDateYearOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnDateMonthOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnDateDayOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnTimeHourOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnTimeMinuteOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnTimeSecondOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function FnTimeMilliSecondOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    { game proxy }
    function Game_GetEngine(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Game_NM(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Game_NumberExists(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Game_Task(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Game_Node(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    { node }
    function Node_GetPath(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_GetText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_SetText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_GetRoot(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_GetOriginText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_GetUserVariants(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_FromPath(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_GetVisible(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_SetVisible(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_GetDetail(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_SetDetail(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_GetActiveOriginTextIndex(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_SetActiveOriginTextIndex(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_GetNoVisibleTimeCanShowEffect(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_SetNoVisibleTimeCanShowEffect(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_GetActivePlanIndex(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_SetActivePlanIndex(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_GetJumpInteractiveNode(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_SetJumpInteractiveNode(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_GetOwnerInteractiveNode(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Node_GetPlanJumpTable(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    { task }
    function Task_Open(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_Close(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_Finish(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_UnFinish(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_ResetProgressState(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_GetIsClose(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_GetIsOpened(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_GetIsFinished(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_GetID(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_GetName(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_SetName(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_GetText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_SetText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_GetStateInformation(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_GetUserVariants(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_GetSilence(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_SetSilence(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_GetEnabledTimer(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_SetEnabledTimer(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_GetTriggerCycle(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Task_SetTriggerCycle(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    { number module }
    function NM_GetCurrentValue(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetCurrentValue(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetOriginValue(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetOriginValue(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetCurrentAsInteger(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetCurrentAsInteger(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetCurrentAsDouble(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetCurrentAsDouble(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetCurrentAsSingle(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetCurrentAsSingle(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetCurrentAsString(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetCurrentAsString(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetCurrentAsBool(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetCurrentAsBool(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetOriginAsInteger(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetOriginAsInteger(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetOriginAsDouble(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetOriginAsDouble(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetOriginAsBool(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetOriginAsBool(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetName(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetName(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetSymbolName(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetDescription(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetDescription(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_GetDetailDescription(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_SetDetailDescription(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_UpdateValue(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function NM_DoClick(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    { hash variant list / string list }
    function HVL_GetDefaultValue(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function HVL_Exists(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function HVL_Clear(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function SL_Clear(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function SL_Add(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function SL_GetCount(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function SL_GetText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function SL_SetText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    { engine }
    function Eng_Update(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_OpenNumber2(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_OpenNumber1(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_CloseNumber(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_NumberIsOpen(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_NumberCanPostInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_CloseAllNumber(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_NodeIsActive(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_Click(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_NodeJump(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_PopupJump(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetPopupBack(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetCustomEnviroments(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetFeelEnviroments(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetDefaultFeelEnviroments(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_DisableSaveState(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_EnabledSaveState(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_Clear(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_Quit(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_PostTextInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_PostObjectTextInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_PostHighlightText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_PostObjectHighlightText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_PostImage(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_PostObjectImage(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_PostVideo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_PostBubbleMedia(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_PlaySound(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_PlayMusic(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_StopMusic(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_OpenMenu(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_CloseMenu(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_StartBattle(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetButtonCanvas(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetChoiceCanvas(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetMenuCanvas(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetBattleCanvas(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_ClearButtonCanvases(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_CanvasEvent(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_ClearHighlightText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_ClearImage(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_ClearHighlightTextAndImage(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_ShowTask(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetInteractiveText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetInteractive(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetRootNode(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetTask(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetCurrentTask(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetCurrentTask(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetNumberChangedTimeInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetNumberChangedTimeInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetTaskOpenInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetTaskOpenInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetTaskFinishInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetTaskFinishInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetDebugEnabled(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetDebugEnabled(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetGameSpeed(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_SetGameSpeed(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetNumberCount(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_NumberByIndex(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_ExistsResourceStream(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Eng_GetResourceStream(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
    function Stream_GetSize(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
  end;
implementation

uses Math,
  Z.UnicodeMixedLib, Z.DFE, Z.PascalScript.Parsing;

var
  GActiveRuntime: TContextScriptRuntime = nil;
  GHandlers: TObject = nil;
  GPendingClickTarget: TObject = nil;
  GPendingClickProc: string = '';

function TakePendingScriptClick(out ATarget: TObject; out AProcName: string): Boolean;
begin
  ATarget := GPendingClickTarget;
  AProcName := GPendingClickProc;
  GPendingClickTarget := nil;
  GPendingClickProc := '';
  Result := (AProcName <> '');
end;

function ScriptToHostText(const s: string): SystemString;
{ Z.PascalScript string values use the system ANSI codepage on FPC (CP936
  here); zContextEngine core strings are raw UTF-8.  Convert at the boundary
  without tagging the result as CP_UTF8, so plain AnsiString assignments keep
  the UTF-8 bytes untouched. }
var
  u: UnicodeString;
  b: RawByteString;
begin
  if s = '' then
    Exit('');
  u := UnicodeString(s);
  b := UTF8Encode(u);
  SetLength(Result, Length(b));
  if Length(b) > 0 then
    Move(b[1], Result[1], Length(b));
end;

function HostToScriptText(const s: SystemString): string;
var
  u: UnicodeString;
begin
  if s = '' then
    Exit('');
  u := UTF8Decode(RawByteString(s));
  Result := string(u);
end;

function ActiveContextScriptRuntime: TContextScriptRuntime;
begin
  Result := GActiveRuntime;
end;

{ ------------------------------------------------------------------------- }
{ value helpers                                                              }
{ ------------------------------------------------------------------------- }

function NativeToVariant(const V: TZPSValue): Variant;
begin
  case V.Kind of
    zvInteger: Result := V.IntValue;
    zvFloat: Result := V.FloatValue;
    zvBoolean: Result := V.BoolValue;
    zvString: Result := V.StrValue;
    zvVariant: Result := V.VariantValue;
    zvObject:
      begin
        // FPC Variants cannot carry TObject directly; object-passing host
        // methods take ZPSArgObj/typed objects instead.
        if V.ObjValue = nil then
          Result := Null
        else
          Result := Null;
      end;
  else
    Result := Null;
  end;
end;

function ToVarname(const S: string): TP_String;
begin
  Result.Text := S;
end;

{ ------------------------------------------------------------------------- }
{ TContextGameHost                                                           }
{ ------------------------------------------------------------------------- }

constructor TContextGameHost.Create(ART: TContextScriptRuntime);
begin
  inherited Create;
  FRuntime := ART;
end;

function TContextGameHost.GetEngine: TContextInterfaceDataEngine;
begin
  Result := FRuntime.Engine;
end;

function TContextGameHost.NM(const AName: string): TNumberModule;
begin
  Result := FRuntime.Engine.Number[AName];
end;

function TContextGameHost.Task(const AName: string): TTaskBase;
begin
  Result := FRuntime.ResolveTaskName(AName);
end;

function TContextGameHost.Node(const ASymbol: string): TContextEngineNodeBase;
begin
  Result := FRuntime.ResolveNodeSymbol(ASymbol);
end;

{ ------------------------------------------------------------------------- }
{ TCompiledScript                                                            }
{ ------------------------------------------------------------------------- }

destructor TCompiledScript.Destroy;
begin
  if Engine <> nil then
    FreeAndNil(Engine);
  inherited Destroy;
end;

function TCompiledScript.HasProc(const AProc: string): Boolean;
begin
  Result := (Engine <> nil) and LoadOk and
    (Engine.Interpreter <> nil) and
    (Engine.Interpreter.FindMethod(ToVarname(AProc)) <> nil);
end;

{ ------------------------------------------------------------------------- }
{ TContextScriptUnitProvider                                                 }
{ ------------------------------------------------------------------------- }

constructor TContextScriptUnitProvider.Create;
begin
  inherited Create;
  FNames := TStringList.Create;
  FSources := TStringList.Create;
end;

destructor TContextScriptUnitProvider.Destroy;
begin
  FNames.Free;
  FSources.Free;
  inherited Destroy;
end;

procedure TContextScriptUnitProvider.Clear;
begin
  FNames.Clear;
  FSources.Clear;
end;

procedure TContextScriptUnitProvider.AddUnit(const AName, ASource: string);
begin
  FNames.Add(LowerCase(Trim(AName)));
  FSources.Add(ASource);
end;

function TContextScriptUnitProvider.FindUnit(const AUnitName: string): Integer;
begin
  Result := FNames.IndexOf(LowerCase(Trim(AUnitName)));
end;

function TContextScriptUnitProvider.ResolveUnit(const AUnitName: string;
  out AFileName: string): Boolean;
begin
  if FindUnit(AUnitName) >= 0 then
  begin
    AFileName := 'memory://' + AUnitName;
    Result := True;
  end
  else
  begin
    AFileName := '';
    Result := False;
  end;
end;

function TContextScriptUnitProvider.ReadUnitText(const AUnitName,
  AFileName: string; AText: TPascalStringList): Boolean;
var
  idx: Integer;
begin
  idx := FindUnit(AUnitName);
  if idx >= 0 then
  begin
    AText.Text := FSources[idx];
    Result := True;
  end
  else
    Result := False;
end;

{ ------------------------------------------------------------------------- }
{ Host handlers (registered with Z.PascalScript)                             }
{ ------------------------------------------------------------------------- }


function TContextScriptHostHandlers.FnHostGame(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if (GActiveRuntime <> nil) and (GActiveRuntime.GameHost <> nil) then
    Result := ZPSObj(GActiveRuntime.GameHost)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.FnSelfObject(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if ContextCallbackObject <> nil then
    Result := ZPSObj(ContextCallbackObject)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.FnUVGet(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var
  vl: THashVariantList;
  key: string;
begin
  vl := THashVariantList(ZPSArgObj(AArgs, 0));
  key := ZPSArgStr(AArgs, 1);
  if vl = nil then
    Result := ZPSVariant(Null)
  else
    Result := ZPSVariant(vl.GetDefaultValue(key, Null));
end;

function TContextScriptHostHandlers.FnUVSet(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var
  vl: THashVariantList;
begin
  vl := THashVariantList(ZPSArgObj(AArgs, 0));
  if vl <> nil then
    vl.KeyValue[ZPSArgStr(AArgs, 1)] := NativeToVariant(ZPSArg(AArgs, 2));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.FnNMVarToStr(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  Result := ZPSStr(HostToScriptText(NMVarToStr(NativeToVariant(ZPSArg(AArgs, 0)))));
end;

function TContextScriptHostHandlers.FnDeleteFirstStr(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  Result := ZPSStr(HostToScriptText(DeleteFirstStr(ScriptToHostText(ZPSArgStr(AArgs, 0)), ScriptToHostText(ZPSArgStr(AArgs, 1)))));
end;

function TContextScriptHostHandlers.FnRandomRange(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  Result := ZPSInt(Z.ContextEngine.Interface_LIB.RandomRange(ZPSArgInt(AArgs, 0), ZPSArgInt(AArgs, 1)));
end;

function TContextScriptHostHandlers.FnIncMilliSecond(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  Result := ZPSFloat(IncMilliSecond2DateTime(ZPSArgFloat(AArgs, 0), ZPSArgInt(AArgs, 1)));
end;

function TContextScriptHostHandlers.FnLongDateToStr(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  Result := ZPSStr(LongDateToStr(ZPSArgFloat(AArgs, 0)));
end;

function TContextScriptHostHandlers.FnLongTimeToStr(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  Result := ZPSStr(LongTimeToStr(ZPSArgFloat(AArgs, 0)));
end;

function TContextScriptHostHandlers.FnStrToLongDateTime(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  Result := ZPSFloat(StrToLongDateTime(ZPSArgStr(AArgs, 0)));
end;

function TContextScriptHostHandlers.FnDateYearOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var y, m, d: Word; v: TDateTime;
begin
  v := ZPSArgFloat(AArgs, 0);
  DecodeDate(v, y, m, d);
  Result := ZPSInt(y);
end;

function TContextScriptHostHandlers.FnDateMonthOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var y, m, d: Word; v: TDateTime;
begin
  v := ZPSArgFloat(AArgs, 0);
  DecodeDate(v, y, m, d);
  Result := ZPSInt(m);
end;

function TContextScriptHostHandlers.FnDateDayOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var y, m, d: Word; v: TDateTime;
begin
  v := ZPSArgFloat(AArgs, 0);
  DecodeDate(v, y, m, d);
  Result := ZPSInt(d);
end;

function TContextScriptHostHandlers.FnTimeHourOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var h, mi, s, ms: Word; v: TDateTime;
begin
  v := ZPSArgFloat(AArgs, 0);
  DecodeTime(v, h, mi, s, ms);
  Result := ZPSInt(h);
end;

function TContextScriptHostHandlers.FnTimeMinuteOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var h, mi, s, ms: Word; v: TDateTime;
begin
  v := ZPSArgFloat(AArgs, 0);
  DecodeTime(v, h, mi, s, ms);
  Result := ZPSInt(mi);
end;

function TContextScriptHostHandlers.FnTimeSecondOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var h, mi, s, ms: Word; v: TDateTime;
begin
  v := ZPSArgFloat(AArgs, 0);
  DecodeTime(v, h, mi, s, ms);
  Result := ZPSInt(s);
end;

function TContextScriptHostHandlers.FnTimeMilliSecondOf(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var h, mi, s, ms: Word; v: TDateTime;
begin
  v := ZPSArgFloat(AArgs, 0);
  DecodeTime(v, h, mi, s, ms);
  Result := ZPSInt(ms);
end;

function TContextScriptHostHandlers.Game_GetEngine(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextGameHost then
    Result := ZPSObj(TContextGameHost(AInstance).GetEngine)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Game_NM(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var nm: TNumberModule;
begin
  if AInstance is TContextGameHost then
  begin
    nm := TContextGameHost(AInstance).NM(ZPSArgStr(AArgs, 0));
    if nm <> nil then
      Result := ZPSObj(nm)
    else
      Result := ZPSVoid;
  end
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Game_NumberExists(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextGameHost then
    Result := ZPSBool(TContextGameHost(AInstance).NM(ZPSArgStr(AArgs, 0)) <> nil)
  else
    Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Game_Task(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var t: TTaskBase;
begin
  if AInstance is TContextGameHost then
  begin
    t := TContextGameHost(AInstance).Task(ZPSArgStr(AArgs, 0));
    if t <> nil then
      Result := ZPSObj(t)
    else
      Result := ZPSVoid;
  end
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Game_Node(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var n: TContextEngineNodeBase;
begin
  if AInstance is TContextGameHost then
  begin
    n := TContextGameHost(AInstance).Node(ZPSArgStr(AArgs, 0));
    if n <> nil then
      Result := ZPSObj(n)
    else
      Result := ZPSVoid;
  end
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_GetPath(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineNodeBase then
    Result := ZPSStr(TContextEngineNodeBase(AInstance).Path)
  else
    Result := ZPSStr('');
end;

function TContextScriptHostHandlers.Node_GetText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineNodeBase then
    Result := ZPSStr(HostToScriptText(TContextEngineNodeBase(AInstance).Text))
  else
    Result := ZPSStr('');
end;

function TContextScriptHostHandlers.Node_SetText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineNodeBase then
    TContextEngineNodeBase(AInstance).Text := ScriptToHostText(ZPSArgStr(AArgs, 0));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_GetRoot(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineNodeBase then
    Result := ZPSObj(TContextEngineNodeBase(AInstance).ROOT)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_GetOriginText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveNode then
    Result := ZPSObj(TContextEngineInteractiveNode(AInstance).OriginText)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_GetUserVariants(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineNodeBase then
    Result := ZPSObj(TContextEngineNodeBase(AInstance).UserVariants)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_FromPath(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var n: TContextEngineNodeBase;
begin
  n := nil;
  if AInstance is TContextEngineNodeBase then
    n := TContextEngineNodeBase(AInstance).FromPath(ZPSArgStr(AArgs, 0));
  if n <> nil then
    Result := ZPSObj(n)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_GetVisible(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  Result := ZPSBool(False);
  if AInstance is TContextEngineInteractiveSubNode then
    Result := ZPSBool(TContextEngineInteractiveSubNode(AInstance).Visible)
  else if AInstance is TContextEngineInteractivePopupBackNode then
    Result := ZPSBool(TContextEngineInteractivePopupBackNode(AInstance).Visible);
end;

function TContextScriptHostHandlers.Node_SetVisible(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveSubNode then
    TContextEngineInteractiveSubNode(AInstance).Visible := ZPSArgBool(AArgs, 0)
  else if AInstance is TContextEngineInteractivePopupBackNode then
    TContextEngineInteractivePopupBackNode(AInstance).Visible := ZPSArgBool(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_GetDetail(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveSubNode then
    Result := ZPSStr(HostToScriptText(TContextEngineInteractiveSubNode(AInstance).detail))
  else
    Result := ZPSStr('');
end;

function TContextScriptHostHandlers.Node_SetDetail(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveSubNode then
    TContextEngineInteractiveSubNode(AInstance).detail := ScriptToHostText(ZPSArgStr(AArgs, 0));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_GetActiveOriginTextIndex(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveNode then
    Result := ZPSInt(TContextEngineInteractiveNode(AInstance).ActiveOriginTextIndex)
  else
    Result := ZPSInt(0);
end;

function TContextScriptHostHandlers.Node_SetActiveOriginTextIndex(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveNode then
    TContextEngineInteractiveNode(AInstance).ActiveOriginTextIndex := ZPSArgInt(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_GetNoVisibleTimeCanShowEffect(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveSubNode then
    Result := ZPSBool(TContextEngineInteractiveSubNode(AInstance).NoVisibleTimeCanShowEffect)
  else
    Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Node_SetNoVisibleTimeCanShowEffect(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveSubNode then
    TContextEngineInteractiveSubNode(AInstance).NoVisibleTimeCanShowEffect := ZPSArgBool(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_GetActivePlanIndex(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveSubNode then
    Result := ZPSInt(TContextEngineInteractiveSubNode(AInstance).ActivePlanIndex)
  else
    Result := ZPSInt(0);
end;

function TContextScriptHostHandlers.Node_SetActivePlanIndex(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveSubNode then
    TContextEngineInteractiveSubNode(AInstance).ActivePlanIndex := ZPSArgInt(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_GetJumpInteractiveNode(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveSubNode then
    Result := ZPSStr(TContextEngineInteractiveSubNode(AInstance).JumpInteractiveNode)
  else
    Result := ZPSStr('');
end;

function TContextScriptHostHandlers.Node_SetJumpInteractiveNode(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveSubNode then
    TContextEngineInteractiveSubNode(AInstance).JumpInteractiveNode := ZPSArgStr(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_GetOwnerInteractiveNode(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var n: TContextEngineInteractiveNode;
begin
  n := nil;
  if AInstance is TContextEngineInteractiveSubNode then
    n := TContextEngineInteractiveSubNode(AInstance).GetOwnerInteractiveNode
  else if AInstance is TContextEngineInteractivePopupBackNode then
    n := TContextEngineInteractivePopupBackNode(AInstance).GetOwnerInteractiveNode;
  if n <> nil then
    Result := ZPSObj(n)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Node_GetPlanJumpTable(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextEngineInteractiveSubNode then
    Result := ZPSObj(TContextEngineInteractiveSubNode(AInstance).PlanJumpTable)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Task_Open(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then TTaskBase(AInstance).Open;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Task_Close(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then TTaskBase(AInstance).Close;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Task_Finish(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then TTaskBase(AInstance).Finish;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Task_UnFinish(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then TTaskBase(AInstance).UnFinish;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Task_ResetProgressState(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskForTimeClock then TTaskForTimeClock(AInstance).ResetProgressState;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Task_GetIsClose(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then
    Result := ZPSBool(TTaskBase(AInstance).IsClose)
  else
    Result := ZPSBool(True);
end;

function TContextScriptHostHandlers.Task_GetIsOpened(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then
    Result := ZPSBool(TTaskBase(AInstance).IsOpened)
  else
    Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Task_GetIsFinished(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then
    Result := ZPSBool(TTaskBase(AInstance).IsFinished)
  else
    Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Task_GetID(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then
    Result := ZPSInt(TTaskBase(AInstance).ID)
  else
    Result := ZPSInt(0);
end;

function TContextScriptHostHandlers.Task_GetName(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then
    Result := ZPSStr(HostToScriptText(TTaskBase(AInstance).Name))
  else
    Result := ZPSStr('');
end;

function TContextScriptHostHandlers.Task_SetName(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then
    TTaskBase(AInstance).Name := ScriptToHostText(ZPSArgStr(AArgs, 0));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Task_GetText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then
    Result := ZPSStr(HostToScriptText(TTaskBase(AInstance).Text))
  else
    Result := ZPSStr('');
end;

function TContextScriptHostHandlers.Task_SetText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then
    TTaskBase(AInstance).Text := ScriptToHostText(ZPSArgStr(AArgs, 0));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Task_GetStateInformation(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then
    Result := ZPSStr(HostToScriptText(TTaskBase(AInstance).StateInformation))
  else
    Result := ZPSStr('');
end;

function TContextScriptHostHandlers.Task_GetUserVariants(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then
    Result := ZPSObj(TTaskBase(AInstance).UserVariants)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Task_GetSilence(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then
    Result := ZPSBool(TTaskBase(AInstance).Silence)
  else
    Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Task_SetSilence(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskBase then
    TTaskBase(AInstance).Silence := ZPSArgBool(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Task_GetEnabledTimer(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskForTimeClock then
    Result := ZPSBool(TTaskForTimeClock(AInstance).EnabledTimer)
  else
    Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Task_SetEnabledTimer(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskForTimeClock then
    TTaskForTimeClock(AInstance).EnabledTimer := ZPSArgBool(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Task_GetTriggerCycle(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskForTimeClock then
    Result := ZPSFloat(TTaskForTimeClock(AInstance).TriggerCycle)
  else
    Result := ZPSFloat(0);
end;

function TContextScriptHostHandlers.Task_SetTriggerCycle(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TTaskForTimeClock then
    TTaskForTimeClock(AInstance).TriggerCycle := ZPSArgFloat(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetCurrentValue(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then
    Result := ZPSVariant(TNumberModule(AInstance).CurrentValue)
  else
    Result := ZPSVariant(Null);
end;

function TContextScriptHostHandlers.NM_SetCurrentValue(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then
    TNumberModule(AInstance).CurrentValue := NativeToVariant(AArgs[0]);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetOriginValue(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then
    Result := ZPSVariant(TNumberModule(AInstance).OriginValue)
  else
    Result := ZPSVariant(Null);
end;

function TContextScriptHostHandlers.NM_SetOriginValue(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then
    TNumberModule(AInstance).OriginValue := NativeToVariant(AArgs[0]);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetCurrentAsInteger(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then Result := ZPSInt(TNumberModule(AInstance).CurrentAsInteger) else Result := ZPSInt(0);
end;

function TContextScriptHostHandlers.NM_SetCurrentAsInteger(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then TNumberModule(AInstance).CurrentAsInteger := ZPSArgInt(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetCurrentAsDouble(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then Result := ZPSFloat(TNumberModule(AInstance).CurrentAsDouble) else Result := ZPSFloat(0);
end;

function TContextScriptHostHandlers.NM_SetCurrentAsDouble(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then TNumberModule(AInstance).CurrentAsDouble := ZPSArgFloat(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetCurrentAsSingle(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then Result := ZPSFloat(TNumberModule(AInstance).CurrentAsSingle) else Result := ZPSFloat(0);
end;

function TContextScriptHostHandlers.NM_SetCurrentAsSingle(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then TNumberModule(AInstance).CurrentAsSingle := ZPSArgFloat(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetCurrentAsString(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then Result := ZPSStr(HostToScriptText(TNumberModule(AInstance).CurrentAsString)) else Result := ZPSStr('');
end;

function TContextScriptHostHandlers.NM_SetCurrentAsString(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then TNumberModule(AInstance).CurrentAsString := ScriptToHostText(ZPSArgStr(AArgs, 0));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetCurrentAsBool(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then Result := ZPSBool(TNumberModule(AInstance).CurrentAsBool) else Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.NM_SetCurrentAsBool(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then TNumberModule(AInstance).CurrentAsBool := ZPSArgBool(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetOriginAsInteger(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then Result := ZPSInt(TNumberModule(AInstance).OriginAsInteger) else Result := ZPSInt(0);
end;

function TContextScriptHostHandlers.NM_SetOriginAsInteger(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then TNumberModule(AInstance).OriginAsInteger := ZPSArgInt(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetOriginAsDouble(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then Result := ZPSFloat(TNumberModule(AInstance).OriginAsDouble) else Result := ZPSFloat(0);
end;

function TContextScriptHostHandlers.NM_SetOriginAsDouble(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then TNumberModule(AInstance).OriginAsDouble := ZPSArgFloat(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetOriginAsBool(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then Result := ZPSBool(TNumberModule(AInstance).OriginAsBool) else Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.NM_SetOriginAsBool(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then TNumberModule(AInstance).OriginAsBool := ZPSArgBool(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetName(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then Result := ZPSStr(HostToScriptText(TNumberModule(AInstance).Name)) else Result := ZPSStr('');
end;

function TContextScriptHostHandlers.NM_SetName(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then TNumberModule(AInstance).Name := ScriptToHostText(ZPSArgStr(AArgs, 0));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetSymbolName(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then Result := ZPSStr(TNumberModule(AInstance).SymbolName) else Result := ZPSStr('');
end;

function TContextScriptHostHandlers.NM_GetDescription(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then Result := ZPSStr(HostToScriptText(TNumberModule(AInstance).Description)) else Result := ZPSStr('');
end;

function TContextScriptHostHandlers.NM_SetDescription(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then TNumberModule(AInstance).Description := ScriptToHostText(ZPSArgStr(AArgs, 0));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_GetDetailDescription(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then Result := ZPSStr(HostToScriptText(TNumberModule(AInstance).DetailDescription)) else Result := ZPSStr('');
end;

function TContextScriptHostHandlers.NM_SetDetailDescription(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then TNumberModule(AInstance).DetailDescription := ScriptToHostText(ZPSArgStr(AArgs, 0));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_UpdateValue(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then TNumberModule(AInstance).UpdateValue;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.NM_DoClick(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TNumberModule then
    Result := ZPSBool(TNumberModule(AInstance).DoClick)
  else
    Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.HVL_GetDefaultValue(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is THashVariantList then
    Result := ZPSVariant(THashVariantList(AInstance).GetDefaultValue(ZPSArgStr(AArgs, 0), NativeToVariant(ZPSArg(AArgs, 1))))
  else
    Result := ZPSVariant(Null);
end;

function TContextScriptHostHandlers.HVL_Exists(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is THashVariantList then
    Result := ZPSBool(THashVariantList(AInstance).Exists(ZPSArgStr(AArgs, 0)))
  else
    Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.HVL_Clear(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is THashVariantList then THashVariantList(AInstance).Clear;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.SL_Clear(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TStrings then TStrings(AInstance).Clear;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.SL_Add(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TStrings then
    Result := ZPSInt(TStrings(AInstance).Add(ScriptToHostText(ZPSArgStr(AArgs, 0))))
  else
    Result := ZPSInt(-1);
end;

function TContextScriptHostHandlers.SL_GetCount(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TStrings then Result := ZPSInt(TStrings(AInstance).Count) else Result := ZPSInt(0);
end;

function TContextScriptHostHandlers.SL_GetText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TStrings then Result := ZPSStr(HostToScriptText(TStrings(AInstance).Text)) else Result := ZPSStr('');
end;

function TContextScriptHostHandlers.SL_SetText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TStrings then TStrings(AInstance).Text := ScriptToHostText(ZPSArgStr(AArgs, 0));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_Update(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then TContextInterfaceDataEngine(AInstance).Update;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_OpenNumber2(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).OpenNumber(TNumberModule(ZPSArgObj(AArgs, 0)), ZPSArgBool(AArgs, 1));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_OpenNumber1(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).OpenNumber(TNumberModule(ZPSArgObj(AArgs, 0)), False);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_CloseNumber(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).CloseNumber(TNumberModule(ZPSArgObj(AArgs, 0)));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_NumberIsOpen(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    Result := ZPSBool(TContextInterfaceDataEngine(AInstance).NumberIsOpen(TNumberModule(ZPSArgObj(AArgs, 0))))
  else
    Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Eng_NumberCanPostInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    Result := ZPSBool(TContextInterfaceDataEngine(AInstance).NumberCanPostInfo(TNumberModule(ZPSArgObj(AArgs, 0))))
  else
    Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Eng_CloseAllNumber(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then TContextInterfaceDataEngine(AInstance).CloseAllNumber;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_NodeIsActive(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    Result := ZPSBool(TContextInterfaceDataEngine(AInstance).NodeIsActive(TContextEngineNodeBase(ZPSArgObj(AArgs, 0))))
  else
    Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Eng_Click(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).Click(TContextEngineNodeBase(ZPSArgObj(AArgs, 0)));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_NodeJump(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).NodeJump(ZPSArgStr(AArgs, 0));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_PopupJump(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).PopupJump(ZPSArgStr(AArgs, 0));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_GetPopupBack(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var n: TContextEngineInteractiveNode;
begin
  n := nil;
  if AInstance is TContextInterfaceDataEngine then
    n := TContextInterfaceDataEngine(AInstance).PopupBack;
  if n <> nil then Result := ZPSObj(n) else Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_SetCustomEnviroments(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).SetCustomEnviroments(
      ZPSArgBool(AArgs, 0), ZPSArgBool(AArgs, 1), ZPSArgBool(AArgs, 2), ZPSArgBool(AArgs, 3));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_SetFeelEnviroments(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then TContextInterfaceDataEngine(AInstance).SetFeelEnviroments;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_SetDefaultFeelEnviroments(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then TContextInterfaceDataEngine(AInstance).SetDefaultFeelEnviroments;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_DisableSaveState(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then TContextInterfaceDataEngine(AInstance).DisableSaveState;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_EnabledSaveState(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then TContextInterfaceDataEngine(AInstance).EnabledSaveState;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_Clear(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then TContextInterfaceDataEngine(AInstance).Clear;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_Quit(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then TContextInterfaceDataEngine(AInstance).Quit;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_PostTextInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).PostTextInfo(ScriptToHostText(ZPSArgStr(AArgs, 0)));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_PostObjectTextInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var obj: TObject;
begin
  if AInstance is TContextInterfaceDataEngine then
  begin
    obj := ZPSArgObj(AArgs, 0);
    if obj is TCore_Object then
      TContextInterfaceDataEngine(AInstance).PostObjectTextInfo(TCore_Object(obj), ScriptToHostText(ZPSArgStr(AArgs, 1)))
    else if obj = nil then
      TContextInterfaceDataEngine(AInstance).PostTextInfo(ScriptToHostText(ZPSArgStr(AArgs, 1)));
  end;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_PostHighlightText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var
  prevTarget: TObject;
  prevProc: string;
  procName: string;
begin
  if AInstance is TContextInterfaceDataEngine then
  begin
    procName := ZPSArgStr(AArgs, 5);
    prevTarget := GPendingClickTarget;
    prevProc := GPendingClickProc;
    try
      if procName <> '' then
      begin
        GPendingClickTarget := ContextCallbackObject;
        GPendingClickProc := procName;
      end
      else
      begin
        GPendingClickTarget := nil;
        GPendingClickProc := '';
      end;
      TContextInterfaceDataEngine(AInstance).PostHighlightText(
        ScriptToHostText(ZPSArgStr(AArgs, 0)), ScriptToHostText(ZPSArgStr(AArgs, 1)), ScriptToHostText(ZPSArgStr(AArgs, 2)),
        ZPSArgBool(AArgs, 3), NativeToVariant(ZPSArg(AArgs, 4)), nil);
    finally
      GPendingClickTarget := prevTarget;
      GPendingClickProc := prevProc;
    end;
  end;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_PostObjectHighlightText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var
  obj: TObject;
  prevTarget: TObject;
  prevProc: string;
  procName: string;
begin
  if AInstance is TContextInterfaceDataEngine then
  begin
    obj := ZPSArgObj(AArgs, 0);
    procName := ZPSArgStr(AArgs, 6);
    prevTarget := GPendingClickTarget;
    prevProc := GPendingClickProc;
    try
      if procName <> '' then
      begin
        GPendingClickTarget := ContextCallbackObject;
        GPendingClickProc := procName;
      end
      else
      begin
        GPendingClickTarget := nil;
        GPendingClickProc := '';
      end;
      if obj is TCore_Object then
        TContextInterfaceDataEngine(AInstance).PostObjectHighlightText(TCore_Object(obj),
          ScriptToHostText(ZPSArgStr(AArgs, 1)), ScriptToHostText(ZPSArgStr(AArgs, 2)), ScriptToHostText(ZPSArgStr(AArgs, 3)),
          ZPSArgBool(AArgs, 4), NativeToVariant(ZPSArg(AArgs, 5)), nil)
      else
        TContextInterfaceDataEngine(AInstance).PostHighlightText(
          ScriptToHostText(ZPSArgStr(AArgs, 1)), ScriptToHostText(ZPSArgStr(AArgs, 2)), ScriptToHostText(ZPSArgStr(AArgs, 3)),
          ZPSArgBool(AArgs, 4), NativeToVariant(ZPSArg(AArgs, 5)), nil);
    finally
      GPendingClickTarget := prevTarget;
      GPendingClickProc := prevProc;
    end;
  end;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_PostImage(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var
  prevTarget: TObject;
  prevProc: string;
  procName: string;
begin
  if AInstance is TContextInterfaceDataEngine then
  begin
    procName := ZPSArgStr(AArgs, 5);
    prevTarget := GPendingClickTarget;
    prevProc := GPendingClickProc;
    try
      if procName <> '' then
      begin
        GPendingClickTarget := ContextCallbackObject;
        GPendingClickProc := procName;
      end
      else
      begin
        GPendingClickTarget := nil;
        GPendingClickProc := '';
      end;
      TContextInterfaceDataEngine(AInstance).PostImage(
        ScriptToHostText(ZPSArgStr(AArgs, 0)), ScriptToHostText(ZPSArgStr(AArgs, 1)), ScriptToHostText(ZPSArgStr(AArgs, 2)),
        ZPSArgBool(AArgs, 3), NativeToVariant(ZPSArg(AArgs, 4)), nil);
    finally
      GPendingClickTarget := prevTarget;
      GPendingClickProc := prevProc;
    end;
  end;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_PostObjectImage(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var
  obj: TObject;
  prevTarget: TObject;
  prevProc: string;
  procName: string;
begin
  if AInstance is TContextInterfaceDataEngine then
  begin
    obj := ZPSArgObj(AArgs, 0);
    procName := ZPSArgStr(AArgs, 6);
    prevTarget := GPendingClickTarget;
    prevProc := GPendingClickProc;
    try
      if procName <> '' then
      begin
        GPendingClickTarget := ContextCallbackObject;
        GPendingClickProc := procName;
      end
      else
      begin
        GPendingClickTarget := nil;
        GPendingClickProc := '';
      end;
      if obj is TCore_Object then
        TContextInterfaceDataEngine(AInstance).PostObjectImage(TCore_Object(obj),
          ScriptToHostText(ZPSArgStr(AArgs, 1)), ScriptToHostText(ZPSArgStr(AArgs, 2)), ScriptToHostText(ZPSArgStr(AArgs, 3)),
          ZPSArgBool(AArgs, 4), NativeToVariant(ZPSArg(AArgs, 5)), nil)
      else
        TContextInterfaceDataEngine(AInstance).PostImage(
          ScriptToHostText(ZPSArgStr(AArgs, 1)), ScriptToHostText(ZPSArgStr(AArgs, 2)), ScriptToHostText(ZPSArgStr(AArgs, 3)),
          ZPSArgBool(AArgs, 4), NativeToVariant(ZPSArg(AArgs, 5)), nil);
    finally
      GPendingClickTarget := prevTarget;
      GPendingClickProc := prevProc;
    end;
  end;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_PostVideo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var
  prevTarget: TObject;
  prevProc: string;
  procName: string;
begin
  if AInstance is TContextInterfaceDataEngine then
  begin
    procName := ZPSArgStr(AArgs, 5);
    prevTarget := GPendingClickTarget;
    prevProc := GPendingClickProc;
    try
      if procName <> '' then
      begin
        GPendingClickTarget := ContextCallbackObject;
        GPendingClickProc := procName;
      end
      else
      begin
        GPendingClickTarget := nil;
        GPendingClickProc := '';
      end;
      TContextInterfaceDataEngine(AInstance).PostVideo(
        ScriptToHostText(ZPSArgStr(AArgs, 0)), ScriptToHostText(ZPSArgStr(AArgs, 1)), ScriptToHostText(ZPSArgStr(AArgs, 2)),
        ZPSArgBool(AArgs, 3), NativeToVariant(ZPSArg(AArgs, 4)), nil);
    finally
      GPendingClickTarget := prevTarget;
      GPendingClickProc := prevProc;
    end;
  end;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_PostBubbleMedia(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).PostBubbleMedia(
      ScriptToHostText(ZPSArgStr(AArgs, 0)), ScriptToHostText(ZPSArgStr(AArgs, 1)),
      ZPSArgBool(AArgs, 2), ZPSArgBool(AArgs, 3));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_PlaySound(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).PlaySound(ScriptToHostText(ZPSArgStr(AArgs, 0)));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_PlayMusic(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).PlayMusic(ScriptToHostText(ZPSArgStr(AArgs, 0)));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_StopMusic(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).StopMusic;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_OpenMenu(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).OpenMenu(ScriptToHostText(ZPSArgStr(AArgs, 0)));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_CloseMenu(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).CloseMenu;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_StartBattle(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).StartBattle(ScriptToHostText(ZPSArgStr(AArgs, 0)));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_SetButtonCanvas(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var
  target, spec: SystemString;
begin
  if AInstance is TContextInterfaceDataEngine then
  begin
    target := ScriptToHostText(ZPSArgStr(AArgs, 0));
    spec := ScriptToHostText(ZPSArgStr(AArgs, 1));
    TContextInterfaceDataEngine(AInstance).ExtCommand('canvas_set', target + #1 + spec);
  end;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_SetChoiceCanvas(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var
  target, spec: SystemString;
begin
  if AInstance is TContextInterfaceDataEngine then
  begin
    target := 'choice:' + SystemString(IntToStr(ZPSArgInt(AArgs, 0)));
    spec := ScriptToHostText(ZPSArgStr(AArgs, 1));
    TContextInterfaceDataEngine(AInstance).ExtCommand('canvas_set', target + #1 + spec);
  end;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_SetMenuCanvas(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var
  target, spec: SystemString;
begin
  if AInstance is TContextInterfaceDataEngine then
  begin
    target := 'menu:' + SystemString(IntToStr(ZPSArgInt(AArgs, 0)));
    spec := ScriptToHostText(ZPSArgStr(AArgs, 1));
    TContextInterfaceDataEngine(AInstance).ExtCommand('canvas_set', target + #1 + spec);
  end;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_SetBattleCanvas(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var
  target, spec: SystemString;
begin
  if AInstance is TContextInterfaceDataEngine then
  begin
    target := 'battle:' + ScriptToHostText(ZPSArgStr(AArgs, 0));
    spec := ScriptToHostText(ZPSArgStr(AArgs, 1));
    TContextInterfaceDataEngine(AInstance).ExtCommand('canvas_set', target + #1 + spec);
  end;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_ClearButtonCanvases(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).ExtCommand('canvas_clear', '');
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_CanvasEvent(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var
  target, ev, payload: SystemString;
begin
  if AInstance is TContextInterfaceDataEngine then
  begin
    target := ScriptToHostText(ZPSArgStr(AArgs, 0));
    ev := ScriptToHostText(ZPSArgStr(AArgs, 1));
    payload := ScriptToHostText(ZPSArgStr(AArgs, 2));
    TContextInterfaceDataEngine(AInstance).ExtCommand('canvas_event', target + #1 + ev + #1 + payload);
  end;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_ClearHighlightText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).ClearHighlightText;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_ClearImage(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).ClearImage;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_ClearHighlightTextAndImage(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).ClearHighlightTextAndImage;
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_ShowTask(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).ShowTask(TTaskBase(ZPSArgObj(AArgs, 0)));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_GetInteractiveText(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    Result := ZPSStr(HostToScriptText(TContextInterfaceDataEngine(AInstance).InteractiveText))
  else
    Result := ZPSStr('');
end;

function TContextScriptHostHandlers.Eng_GetInteractive(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var n: TContextEngineInteractiveNode;
begin
  n := nil;
  if AInstance is TContextInterfaceDataEngine then n := TContextInterfaceDataEngine(AInstance).Interactive;
  if n <> nil then Result := ZPSObj(n) else Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_GetRootNode(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    Result := ZPSObj(TContextInterfaceDataEngine(AInstance).RootNode)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_GetTask(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if (AInstance is TContextInterfaceDataEngine) and (TContextInterfaceDataEngine(AInstance).Task <> nil) then
    Result := ZPSObj(TContextInterfaceDataEngine(AInstance).Task)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_GetCurrentTask(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if (AInstance is TContextInterfaceDataEngine) and (TContextInterfaceDataEngine(AInstance).CurrentTask <> nil) then
    Result := ZPSObj(TContextInterfaceDataEngine(AInstance).CurrentTask)
  else
    Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_SetCurrentTask(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).CurrentTask := TTaskBase(ZPSArgObj(AArgs, 0));
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_GetNumberChangedTimeInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    Result := ZPSBool(TContextInterfaceDataEngine(AInstance).NumberChangedTimeInfo)
  else Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Eng_SetNumberChangedTimeInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).NumberChangedTimeInfo := ZPSArgBool(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_GetTaskOpenInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    Result := ZPSBool(TContextInterfaceDataEngine(AInstance).TaskOpenInfo)
  else Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Eng_SetTaskOpenInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).TaskOpenInfo := ZPSArgBool(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_GetTaskFinishInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    Result := ZPSBool(TContextInterfaceDataEngine(AInstance).TaskFinishInfo)
  else Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Eng_SetTaskFinishInfo(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).TaskFinishInfo := ZPSArgBool(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_GetDebugEnabled(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    Result := ZPSBool(TContextInterfaceDataEngine(AInstance).DebugEnabled)
  else Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Eng_SetDebugEnabled(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).DebugEnabled := ZPSArgBool(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_GetGameSpeed(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    Result := ZPSFloat(TContextInterfaceDataEngine(AInstance).GameSpeed)
  else Result := ZPSFloat(1);
end;

function TContextScriptHostHandlers.Eng_SetGameSpeed(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    TContextInterfaceDataEngine(AInstance).GameSpeed := ZPSArgFloat(AArgs, 0);
  Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_GetNumberCount(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if (GActiveRuntime <> nil) then
    Result := ZPSInt(GActiveRuntime.NumberCount)
  else
    Result := ZPSInt(0);
end;

function TContextScriptHostHandlers.Eng_NumberByIndex(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var nm: TNumberModule;
begin
  nm := nil;
  if GActiveRuntime <> nil then
    nm := GActiveRuntime.NumberByIndex(ZPSArgInt(AArgs, 0));
  if nm <> nil then Result := ZPSObj(nm) else Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Eng_ExistsResourceStream(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TContextInterfaceDataEngine then
    Result := ZPSBool(TContextInterfaceDataEngine(AInstance).ExistsResourceStream(ZPSArgStr(AArgs, 0)))
  else
    Result := ZPSBool(False);
end;

function TContextScriptHostHandlers.Eng_GetResourceStream(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
var st: TCore_Stream;
begin
  st := nil;
  if AInstance is TContextInterfaceDataEngine then
    st := TContextInterfaceDataEngine(AInstance).GetResourceStream(ZPSArgStr(AArgs, 0));
  if st <> nil then Result := ZPSObj(st) else Result := ZPSVoid;
end;

function TContextScriptHostHandlers.Stream_GetSize(AInstance: TObject; const AArgs: TZPSArgs): TZPSValue;
begin
  if AInstance is TStream then
    Result := ZPSInt(TStream(AInstance).Size)
  else
    Result := ZPSInt(0);
end;

{ ------------------------------------------------------------------------- }
{ Host module registration                                                   }
{ ------------------------------------------------------------------------- }

procedure RegisterProperty(AClass: TZPSHostClassInfo; const AName: string;
  AKind: TZPSValueKind; AGetter: TZPSHostCall; ASetter: TZPSHostCall = nil);
begin
  AClass.AddProperty(AName, AKind, False, AGetter, ASetter);
end;

procedure ZPSRegisterContextScriptHost(ARegistry: TZPSHostRegistry);
var
  H: TContextScriptHostHandlers;
  c: TZPSHostClassInfo;
begin
  H := TContextScriptHostHandlers(GHandlers);
  if H = nil then
    Exit;

  { ----- global helper functions ----- }
  ARegistry.AddFunctionSimple('HostGame', [], zvObject, H.FnHostGame);
  ARegistry.AddFunctionSimple('SelfObject', [], zvObject, H.FnSelfObject);
  ARegistry.AddFunctionSimple('UVGet', [zvObject, zvString], zvVariant, H.FnUVGet);
  ARegistry.AddFunctionSimple('UVSet', [zvObject, zvString, zvVariant], zvVoid, H.FnUVSet);
  ARegistry.AddFunctionSimple('NMVarToStr', [zvVariant], zvString, H.FnNMVarToStr);
    ARegistry.AddFunctionSimple('DeleteFirstStr', [zvString, zvString], zvString, H.FnDeleteFirstStr);
  ARegistry.AddFunctionSimple('RandomRange', [zvInteger, zvInteger], zvInteger, H.FnRandomRange);
  ARegistry.AddFunctionSimple('IncMilliSecond', [zvFloat, zvInteger], zvFloat, H.FnIncMilliSecond);
  ARegistry.AddFunctionSimple('LongDateToStr', [zvFloat], zvString, H.FnLongDateToStr);
  ARegistry.AddFunctionSimple('LongTimeToStr', [zvFloat], zvString, H.FnLongTimeToStr);
  ARegistry.AddFunctionSimple('StrToLongDateTime', [zvString], zvFloat, H.FnStrToLongDateTime);
  ARegistry.AddFunctionSimple('DateYearOf', [zvFloat], zvInteger, H.FnDateYearOf);
  ARegistry.AddFunctionSimple('DateMonthOf', [zvFloat], zvInteger, H.FnDateMonthOf);
  ARegistry.AddFunctionSimple('DateDayOf', [zvFloat], zvInteger, H.FnDateDayOf);
  ARegistry.AddFunctionSimple('TimeHourOf', [zvFloat], zvInteger, H.FnTimeHourOf);
  ARegistry.AddFunctionSimple('TimeMinuteOf', [zvFloat], zvInteger, H.FnTimeMinuteOf);
  ARegistry.AddFunctionSimple('TimeSecondOf', [zvFloat], zvInteger, H.FnTimeSecondOf);
  ARegistry.AddFunctionSimple('TimeMilliSecondOf', [zvFloat], zvInteger, H.FnTimeMilliSecondOf);

  { ----- dummy legacy list class (only used as a variable type) ----- }
  c := ARegistry.AddClass('TCoreClassListForObj', 'TObject', nil);
  if c = nil then ;

  { ----- Game proxy ----- }
  c := ARegistry.AddClass('TContextGameHost', 'TObject', TContextGameHost);
  c.AddMethodSimple('NM', [zvString], zvObject, H.Game_NM);
  c.AddMethodSimple('NumberExists', [zvString], zvBoolean, H.Game_NumberExists);
  c.AddMethodSimple('Task', [zvString], zvObject, H.Game_Task);
  c.AddMethodSimple('Node', [zvString], zvObject, H.Game_Node);
  RegisterProperty(c, 'Engine', zvObject, H.Game_GetEngine);

  { ----- Node classes ----- }
  c := ARegistry.AddClass('TContextEngineNode', 'TObject', TContextEngineNode);
  RegisterProperty(c, 'Path', zvString, H.Node_GetPath);
  RegisterProperty(c, 'Text', zvString, H.Node_GetText, H.Node_SetText);
  RegisterProperty(c, 'Root', zvObject, H.Node_GetRoot);
  RegisterProperty(c, 'OriginText', zvObject, H.Node_GetOriginText);
  RegisterProperty(c, 'UserVariants', zvObject, H.Node_GetUserVariants);
  c.AddMethodSimple('FromPath', [zvString], zvObject, H.Node_FromPath);
  RegisterProperty(c, 'Visible', zvBoolean, H.Node_GetVisible, H.Node_SetVisible);
  RegisterProperty(c, 'Detail', zvString, H.Node_GetDetail, H.Node_SetDetail);
  RegisterProperty(c, 'ActiveOriginTextIndex', zvInteger, H.Node_GetActiveOriginTextIndex, H.Node_SetActiveOriginTextIndex);
  RegisterProperty(c, 'NoVisibleTimeCanShowEffect', zvBoolean, H.Node_GetNoVisibleTimeCanShowEffect, H.Node_SetNoVisibleTimeCanShowEffect);
  RegisterProperty(c, 'ActivePlanIndex', zvInteger, H.Node_GetActivePlanIndex, H.Node_SetActivePlanIndex);
  RegisterProperty(c, 'JumpInteractiveNode', zvString, H.Node_GetJumpInteractiveNode, H.Node_SetJumpInteractiveNode);
  RegisterProperty(c, 'PlanJumpTable', zvObject, H.Node_GetPlanJumpTable);
  c.AddMethodSimple('GetOwnerInteractiveNode', [], zvObject, H.Node_GetOwnerInteractiveNode);

  ARegistry.AddClass('TContextEngineNodeBase', 'TContextEngineNode', TContextEngineNodeBase);
  ARegistry.AddClass('TContextEngineInteractiveNode', 'TContextEngineNode', TContextEngineInteractiveNode);
  ARegistry.AddClass('TContextEngineInteractiveSubNode', 'TContextEngineNode', TContextEngineInteractiveSubNode);
  // Legacy popup-back scripts declare their Node as InteractiveSubNode; keep
  // host-decl inheritance so self assignment stays legal.
  ARegistry.AddClass('TContextEngineInteractivePopupBackNode', 'TContextEngineInteractiveSubNode', TContextEngineInteractivePopupBackNode);
  ARegistry.AddClass('TContextEngineNodeRoot', 'TContextEngineNode', TContextEngineNodeRoot);

  { ----- Task ----- }
  c := ARegistry.AddClass('TTaskBase', 'TObject', TTaskBase);
  c.AddMethodSimple('Open', [], zvVoid, H.Task_Open);
  c.AddMethodSimple('Close', [], zvVoid, H.Task_Close);
  c.AddMethodSimple('Finish', [], zvVoid, H.Task_Finish);
  c.AddMethodSimple('UnFinish', [], zvVoid, H.Task_UnFinish);
  c.AddMethodSimple('ResetProgressState', [], zvVoid, H.Task_ResetProgressState);
  RegisterProperty(c, 'IsClose', zvBoolean, H.Task_GetIsClose);
  RegisterProperty(c, 'IsOpened', zvBoolean, H.Task_GetIsOpened);
  RegisterProperty(c, 'IsFinished', zvBoolean, H.Task_GetIsFinished);
  RegisterProperty(c, 'ID', zvInteger, H.Task_GetID);
  RegisterProperty(c, 'Name', zvString, H.Task_GetName, H.Task_SetName);
  RegisterProperty(c, 'Text', zvString, H.Task_GetText, H.Task_SetText);
  RegisterProperty(c, 'StateInformation', zvString, H.Task_GetStateInformation);
  RegisterProperty(c, 'UserVariants', zvObject, H.Task_GetUserVariants);
  RegisterProperty(c, 'Silence', zvBoolean, H.Task_GetSilence, H.Task_SetSilence);
  RegisterProperty(c, 'EnabledTimer', zvBoolean, H.Task_GetEnabledTimer, H.Task_SetEnabledTimer);
  RegisterProperty(c, 'TriggerCycle', zvFloat, H.Task_GetTriggerCycle, H.Task_SetTriggerCycle);

  c := ARegistry.AddClass('TTaskForTimeClock', 'TTaskBase', TTaskForTimeClock);

  { ----- Number module ----- }
  c := ARegistry.AddClass('TNumberModule', 'TObject', TNumberModule);
  RegisterProperty(c, 'CurrentValue', zvVariant, H.NM_GetCurrentValue, H.NM_SetCurrentValue);
  RegisterProperty(c, 'OriginValue', zvVariant, H.NM_GetOriginValue, H.NM_SetOriginValue);
  RegisterProperty(c, 'CurrentAsInteger', zvInteger, H.NM_GetCurrentAsInteger, H.NM_SetCurrentAsInteger);
  RegisterProperty(c, 'CurrentAsDouble', zvFloat, H.NM_GetCurrentAsDouble, H.NM_SetCurrentAsDouble);
  RegisterProperty(c, 'CurrentAsSingle', zvFloat, H.NM_GetCurrentAsSingle, H.NM_SetCurrentAsSingle);
  RegisterProperty(c, 'CurrentAsString', zvString, H.NM_GetCurrentAsString, H.NM_SetCurrentAsString);
  RegisterProperty(c, 'CurrentAsBool', zvBoolean, H.NM_GetCurrentAsBool, H.NM_SetCurrentAsBool);
  RegisterProperty(c, 'OriginAsInteger', zvInteger, H.NM_GetOriginAsInteger, H.NM_SetOriginAsInteger);
  RegisterProperty(c, 'OriginAsDouble', zvFloat, H.NM_GetOriginAsDouble, H.NM_SetOriginAsDouble);
  RegisterProperty(c, 'OriginAsBool', zvBoolean, H.NM_GetOriginAsBool, H.NM_SetOriginAsBool);
  RegisterProperty(c, 'AsValue', zvVariant, H.NM_GetCurrentValue, H.NM_SetCurrentValue);
  RegisterProperty(c, 'AsInteger', zvInteger, H.NM_GetCurrentAsInteger, H.NM_SetCurrentAsInteger);
  RegisterProperty(c, 'AsDouble', zvFloat, H.NM_GetCurrentAsDouble, H.NM_SetCurrentAsDouble);
  RegisterProperty(c, 'AsSingle', zvFloat, H.NM_GetCurrentAsSingle, H.NM_SetCurrentAsSingle);
  RegisterProperty(c, 'AsString', zvString, H.NM_GetCurrentAsString, H.NM_SetCurrentAsString);
  RegisterProperty(c, 'AsBool', zvBoolean, H.NM_GetCurrentAsBool, H.NM_SetCurrentAsBool);
  RegisterProperty(c, 'Name', zvString, H.NM_GetName, H.NM_SetName);
  RegisterProperty(c, 'SymbolName', zvString, H.NM_GetSymbolName);
  RegisterProperty(c, 'Description', zvString, H.NM_GetDescription, H.NM_SetDescription);
  RegisterProperty(c, 'DetailDescription', zvString, H.NM_GetDetailDescription, H.NM_SetDetailDescription);
  c.AddMethodSimple('UpdateValue', [], zvVoid, H.NM_UpdateValue);
  c.AddMethodSimple('DoClick', [], zvBoolean, H.NM_DoClick);

  { ----- THashVariantList ----- }
  c := ARegistry.AddClass('THashVariantList', 'TObject', THashVariantList);
  c.AddMethodSimple('GetDefaultValue', [zvString, zvVariant], zvVariant, H.HVL_GetDefaultValue);
  c.AddMethodSimple('Exists', [zvString], zvBoolean, H.HVL_Exists);
  c.AddMethodSimple('Clear', [], zvVoid, H.HVL_Clear);

  { ----- TStringList ----- }
  c := ARegistry.AddClass('TStringList', 'TObject', TStringList);
  RegisterProperty(c, 'Count', zvInteger, H.SL_GetCount);
  RegisterProperty(c, 'Text', zvString, H.SL_GetText, H.SL_SetText);
  c.AddMethodSimple('Add', [zvString], zvInteger, H.SL_Add);
  c.AddMethodSimple('Clear', [], zvVoid, H.SL_Clear);

  { ----- Interface engine ----- }
  c := ARegistry.AddClass('TContextInterfaceDataEngine', 'TObject', TContextInterfaceDataEngine);
  c.AddMethodSimple('Update', [], zvVoid, H.Eng_Update);
  c.AddMethodSimple('OpenNumber', [zvObject, zvBoolean], zvVoid, H.Eng_OpenNumber2);
  c.AddMethodSimple('OpenNumber', [zvObject], zvVoid, H.Eng_OpenNumber1);
  c.AddMethodSimple('CloseNumber', [zvObject], zvVoid, H.Eng_CloseNumber);
  c.AddMethodSimple('NumberIsOpen', [zvObject], zvBoolean, H.Eng_NumberIsOpen);
  c.AddMethodSimple('NumberCanPostInfo', [zvObject], zvBoolean, H.Eng_NumberCanPostInfo);
  c.AddMethodSimple('CloseAllNumber', [], zvVoid, H.Eng_CloseAllNumber);
  c.AddMethodSimple('NodeIsActive', [zvObject], zvBoolean, H.Eng_NodeIsActive);
  c.AddMethodSimple('Click', [zvObject], zvVoid, H.Eng_Click);
  c.AddMethodSimple('NodeJump', [zvString], zvVoid, H.Eng_NodeJump);
  c.AddMethodSimple('PopupJump', [zvString], zvVoid, H.Eng_PopupJump);
  RegisterProperty(c, 'PopupBack', zvObject, H.Eng_GetPopupBack);
  c.AddMethodSimple('SetCustomEnviroments', [zvBoolean, zvBoolean, zvBoolean, zvBoolean], zvVoid, H.Eng_SetCustomEnviroments);
  c.AddMethodSimple('SetFeelEnviroments', [], zvVoid, H.Eng_SetFeelEnviroments);
  c.AddMethodSimple('SetDefaultFeelEnviroments', [], zvVoid, H.Eng_SetDefaultFeelEnviroments);
  c.AddMethodSimple('DisableSaveState', [], zvVoid, H.Eng_DisableSaveState);
  c.AddMethodSimple('EnabledSaveState', [], zvVoid, H.Eng_EnabledSaveState);
  c.AddMethodSimple('Clear', [], zvVoid, H.Eng_Clear);
  c.AddMethodSimple('Quit', [], zvVoid, H.Eng_Quit);
  c.AddMethodSimple('PostTextInfo', [zvString], zvVoid, H.Eng_PostTextInfo);
  c.AddMethodSimple('PostObjectTextInfo', [zvObject, zvString], zvVoid, H.Eng_PostObjectTextInfo);
  c.AddMethodSimple('PostHighlightText', [zvString, zvString, zvString, zvBoolean, zvVariant, zvString], zvVoid, H.Eng_PostHighlightText);
  c.AddMethodSimple('PostObjectHighlightText', [zvObject, zvString, zvString, zvString, zvBoolean, zvVariant, zvString], zvVoid, H.Eng_PostObjectHighlightText);
  c.AddMethodSimple('PostImage', [zvString, zvString, zvString, zvBoolean, zvVariant, zvString], zvVoid, H.Eng_PostImage);
  c.AddMethodSimple('PostObjectImage', [zvObject, zvString, zvString, zvString, zvBoolean, zvVariant, zvString], zvVoid, H.Eng_PostObjectImage);
  c.AddMethodSimple('PostVideo', [zvString, zvString, zvString, zvBoolean, zvVariant, zvString], zvVoid, H.Eng_PostVideo);
  c.AddMethodSimple('PostBubbleMedia', [zvString, zvString, zvBoolean, zvBoolean], zvVoid, H.Eng_PostBubbleMedia);
  c.AddMethodSimple('PlaySound', [zvString], zvVoid, H.Eng_PlaySound);
  c.AddMethodSimple('PlayMusic', [zvString], zvVoid, H.Eng_PlayMusic);
  c.AddMethodSimple('StopMusic', [], zvVoid, H.Eng_StopMusic);
  c.AddMethodSimple('OpenMenu', [zvString], zvVoid, H.Eng_OpenMenu);
  c.AddMethodSimple('CloseMenu', [], zvVoid, H.Eng_CloseMenu);
  c.AddMethodSimple('StartBattle', [zvString], zvVoid, H.Eng_StartBattle);
  c.AddMethodSimple('SetButtonCanvas', [zvString, zvString], zvVoid, H.Eng_SetButtonCanvas);
  c.AddMethodSimple('SetChoiceCanvas', [zvInteger, zvString], zvVoid, H.Eng_SetChoiceCanvas);
  c.AddMethodSimple('SetMenuCanvas', [zvInteger, zvString], zvVoid, H.Eng_SetMenuCanvas);
  c.AddMethodSimple('SetBattleCanvas', [zvString, zvString], zvVoid, H.Eng_SetBattleCanvas);
  c.AddMethodSimple('ClearButtonCanvases', [], zvVoid, H.Eng_ClearButtonCanvases);
  c.AddMethodSimple('CanvasEvent', [zvString, zvString, zvString], zvVoid, H.Eng_CanvasEvent);
  c.AddMethodSimple('ClearHighlightText', [], zvVoid, H.Eng_ClearHighlightText);
  c.AddMethodSimple('ClearImage', [], zvVoid, H.Eng_ClearImage);
  c.AddMethodSimple('ClearHighlightTextAndImage', [], zvVoid, H.Eng_ClearHighlightTextAndImage);
  c.AddMethodSimple('ShowTask', [zvObject], zvVoid, H.Eng_ShowTask);
  RegisterProperty(c, 'InteractiveText', zvString, H.Eng_GetInteractiveText);
  RegisterProperty(c, 'Interactive', zvObject, H.Eng_GetInteractive);
  RegisterProperty(c, 'RootNode', zvObject, H.Eng_GetRootNode);
  RegisterProperty(c, 'Task', zvObject, H.Eng_GetTask);
  RegisterProperty(c, 'CurrentTask', zvObject, H.Eng_GetCurrentTask, H.Eng_SetCurrentTask);
  c.AddMethodSimple('GetCurrentTask', [], zvObject, H.Eng_GetCurrentTask);
  c.AddMethodSimple('SetCurrentTask', [zvObject], zvVoid, H.Eng_SetCurrentTask);
  RegisterProperty(c, 'NumberChangedTimeInfo', zvBoolean, H.Eng_GetNumberChangedTimeInfo, H.Eng_SetNumberChangedTimeInfo);
  RegisterProperty(c, 'TaskOpenInfo', zvBoolean, H.Eng_GetTaskOpenInfo, H.Eng_SetTaskOpenInfo);
  RegisterProperty(c, 'TaskFinishInfo', zvBoolean, H.Eng_GetTaskFinishInfo, H.Eng_SetTaskFinishInfo);
  RegisterProperty(c, 'DebugEnabled', zvBoolean, H.Eng_GetDebugEnabled, H.Eng_SetDebugEnabled);
  RegisterProperty(c, 'GameSpeed', zvFloat, H.Eng_GetGameSpeed, H.Eng_SetGameSpeed);
  RegisterProperty(c, 'NumberCount', zvInteger, H.Eng_GetNumberCount);
  c.AddMethodSimple('NumberByIndex', [zvInteger], zvObject, H.Eng_NumberByIndex);
  c.AddMethodSimple('ExistsResourceStream', [zvString], zvBoolean, H.Eng_ExistsResourceStream);
  c.AddMethodSimple('GetResourceStream', [zvString], zvObject, H.Eng_GetResourceStream);

  { ----- TCore_Stream (alias of TStream used by legacy scripts) ----- }
  c := ARegistry.AddClass('TCore_Stream', 'TObject', TStream);
  RegisterProperty(c, 'Size', zvInteger, H.Stream_GetSize);
  { Engine resource entries are TItemStream instances; register the concrete
    class as a TCore_Stream descendant so zvObject results wrap into a value
    assignable to script variables declared as TCore_Stream. }
  ARegistry.AddClass('TItemStream', 'TCore_Stream', TStream);
end;

{ ------------------------------------------------------------------------- }
{ Trigger adapters (shared by all scripted objects)                          }
{ ------------------------------------------------------------------------- }

procedure DispatchNodeEvent(const AEvent: string; const AArgs: array of Variant);
var
  rt: TContextScriptRuntime;
  obj: TObject;
  v: Variant;
begin
  rt := GActiveRuntime;
  obj := ContextCallbackObject;
  if (rt = nil) or (obj = nil) then Exit;
  rt.RunEventForCallback(obj, AEvent, AArgs, v);
end;

procedure NodeAdapterInHere; begin DispatchNodeEvent('InHere', []); end;
procedure NodeAdapterOutHere; begin DispatchNodeEvent('OutHere', []); end;
procedure NodeAdapterDestroy; begin DispatchNodeEvent('OnDestroy', []); end;
procedure NodeAdapterLoaded; begin DispatchNodeEvent('Loaded', []); end;
procedure NodeAdapterProgress(deltaTime: Double); var v: array[0..0] of Variant; begin v[0] := deltaTime; DispatchNodeEvent('Progress', v); end;
procedure NodeAdapterVisible; begin DispatchNodeEvent('OnVisible', []); end;
procedure NodeAdapterJump; begin DispatchNodeEvent('OnJump', []); end;
procedure NodeAdapterPopupJump(popupBackPath: SystemString);
var v: array[0..0] of Variant;
begin
  v[0] := popupBackPath;
  DispatchNodeEvent('OnJump', v);
end;

procedure TaskAdapterGetState; begin DispatchNodeEvent('GetStateInformation', []); end;
procedure TaskAdapterFinish(ID: Integer); var v: array[0..0] of Variant; begin v[0] := ID; DispatchNodeEvent('Finish', v); end;
procedure TaskAdapterUnFinish(ID: Integer); var v: array[0..0] of Variant; begin v[0] := ID; DispatchNodeEvent('UnFinish', v); end;
procedure TaskAdapterOpen(ID: Integer); var v: array[0..0] of Variant; begin v[0] := ID; DispatchNodeEvent('Open', v); end;
procedure TaskAdapterClose(ID: Integer); var v: array[0..0] of Variant; begin v[0] := ID; DispatchNodeEvent('Close', v); end;
procedure TaskAdapterDestroy; begin DispatchNodeEvent('OnDestroy', []); end;
procedure TaskAdapterLoaded; begin DispatchNodeEvent('Loaded', []); end;
procedure TaskAdapterProgress(deltaTime: Double); var v: array[0..0] of Variant; begin v[0] := deltaTime; DispatchNodeEvent('Progress', v); end;
procedure TaskAdapterTimer; begin DispatchNodeEvent('OnTimer', []); end;

procedure NMAdapterDestroy; begin DispatchNodeEvent('OnDestroy', []); end;
procedure NMAdapterLoaded; begin DispatchNodeEvent('Loaded', []); end;
procedure NMAdapterClick(var Handled: Boolean);
var
  rt: TContextScriptRuntime;
  obj: TObject;
  v: Variant;
begin
  rt := GActiveRuntime;
  obj := ContextCallbackObject;
  if (rt = nil) or (obj = nil) then Exit;
  if rt.RunEventForCallback(obj, 'OnClick', [], v) then
    if not VarIsNull(v) then
      Handled := v;
end;
procedure NMAdapterChange(OldValue, NewValue: Variant);
var v: array[0..1] of Variant;
begin
  v[0] := OldValue; v[1] := NewValue;
  DispatchNodeEvent('NMChanged', v);
end;

{ ------------------------------------------------------------------------- }
{ TContextScriptRuntime                                                     }
{ ------------------------------------------------------------------------- }

constructor TContextScriptRuntime.Create(AEngine: TContextInterfaceDataEngine;
  AProject: TV2Project);
begin
  inherited Create;
  FEngine := AEngine;
  FProject := AProject;
  FScripts := TList.Create;
  FTargets := TList.Create;
  FNodeSymbols := TStringList.Create;
  FTaskNames := TList.Create;
  FNumberCache := TCore_ListForObj.Create;
  FProvider := TContextScriptUnitProvider.Create;
  FProjectUnits := TStringList.Create;
  FErrors := TStringList.Create;
  FNotes := TStringList.Create;
  FGameHost := TContextGameHost.Create(Self);
  GActiveRuntime := Self;
end;

destructor TContextScriptRuntime.Destroy;
var
  i: Integer;
begin
  if GActiveRuntime = Self then
    GActiveRuntime := nil;
  for i := 0 to FScripts.Count - 1 do
    TCompiledScript(FScripts[i]).Free;
  FScripts.Free;
  FTargets.Free;
  FNodeSymbols.Free;
  FTaskNames.Free;
  DisposeObject(FNumberCache);
  FProvider.Free;
  FProjectUnits.Free;
  FErrors.Free;
  FNotes.Free;
  FGameHost.Free;
  inherited Destroy;
end;

procedure TContextScriptRuntime.AddError(const s: string);
begin
  FErrors.Add(s);
end;

function TContextScriptRuntime.CurrentUnitList: TStrings;
begin
  Result := FProjectUnits;
end;

function TContextScriptRuntime.Summary: string;
begin
  Result := Format('scripts=%d compiled=%d errors=%d calls=%d',
    [FTotalScripts, FCompiledScripts, FErrors.Count, FExecutedCalls]);
end;

function TContextScriptRuntime.NumberCount: Integer;
begin
  if FNumberCache <> nil then
    Result := FNumberCache.Count
  else
    Result := 0;
end;

function TContextScriptRuntime.NumberByIndex(AIndex: Integer): TNumberModule;
begin
  if (FNumberCache <> nil) and (AIndex >= 0) and (AIndex < FNumberCache.Count) then
    Result := TNumberModule(FNumberCache[AIndex])
  else
    Result := nil;
end;

procedure TContextScriptRuntime.BuildLibraries;
var
  i: Integer;
  su: TV2ScriptUnit;
  note, src: string;
begin
  FProvider.Clear;
  FProjectUnits.Clear;
  for i := 0 to FProject.ScriptUnits.Count - 1 do
  begin
    su := TV2ScriptUnit(FProject.ScriptUnits[i]);
    if Trim(string(su.Source.Text)) = '' then
      Continue;
    src := RewriteLegacyLibraryUnit(string(su.Source.Text), nil, note);
    FProvider.AddUnit(su.Name, src);
    FProjectUnits.Add(su.Name);
    FNotes.Add('library ' + string(su.Name) + ': ' + note);
  end;
end;

function TContextScriptRuntime.FindScriptByTarget(ATarget: TObject): TCompiledScript;
var
  i: Integer;
begin
  for i := 0 to FScripts.Count - 1 do
    if TCompiledScript(FScripts[i]).Target = ATarget then
      Exit(TCompiledScript(FScripts[i]));
  Result := nil;
end;

function TContextScriptRuntime.ResolveNodeSymbol(const ASymbol: string): TContextEngineNodeBase;
var
  i: Integer;
begin
  for i := 0 to FNodeSymbols.Count - 1 do
    if SameText(FNodeSymbols[i], ASymbol) then
      Exit(TContextEngineNodeBase(FTaskNames[i]));
  Result := nil;
end;

function TContextScriptRuntime.ResolveTaskName(const AName: string): TTaskBase;
var
  i: Integer;
begin
  for i := 0 to FTaskNames.Count - 1 do
    if SameText(FNodeSymbols[i], AName) then
      Exit(TTaskBase(FTaskNames[i]));
  Result := nil;
end;

function TContextScriptRuntime.AddScript(AKind: TContextScriptKind;
  ATarget: TObject; const AName, ASource: string): TCompiledScript;
var
  note, rewritten: string;
  e: TZPascalScriptEngine;
begin
  Inc(FTotalScripts);
  Result := TCompiledScript.Create;
  Result.Name := AName;
  Result.Kind := AKind;
  Result.Target := ATarget;
  Result.OriginalSource := ASource;
  if AKind = cskNode then
    rewritten := RewriteLegacyFragment(ASource, 'zctx_s' + IntToStr(FTotalScripts),
      FProjectUnits, note)
  else
    rewritten := RewriteLegacyFragment(ASource, 'zctx_s' + IntToStr(FTotalScripts),
      FProjectUnits, note);
  Result.RewrittenSource := rewritten;
  Result.RewriteNotes := note;
  if note <> '' then
    FNotes.Add(AName + ': ' + note);

  e := TZPascalScriptEngine.Create;
  Result.Engine := e;
  e.RegisterHostModule(@ZPSRegisterContextScriptHost);
  e.OnResolveUnit := FProvider.ResolveUnit;
  e.OnReadUnitText := FProvider.ReadUnitText;
  e.StrictUnitResolution := True;
  try
    Result.LoadOk := e.Load(rewritten);
    if not Result.LoadOk then
    begin
      Result.LoadError := e.LastError;
      if Result.LoadError = '' then
        Result.LoadError := 'load failed';
      AddError(AName + ': ' + Result.LoadError);
    end
    else
      Inc(FCompiledScripts);
  except
    on ex: Exception do
    begin
      Result.LoadOk := False;
      Result.LoadError := 'exception: ' + ex.Message;
      AddError(AName + ': ' + Result.LoadError);
    end;
  end;
  FScripts.Add(Result);
  FTargets.Add(ATarget);
end;

procedure TContextScriptRuntime.AttachNode(ANode: TContextEngineNodeBase;
  AScript: TCompiledScript);
begin
  if ANode is TContextEngineNodeRoot then
    TContextEngineNodeRoot(ANode).SetNodeRootTriggerIntf(
      @NodeAdapterDestroy, @NodeAdapterLoaded, @NodeAdapterProgress)
  else if ANode is TContextEngineInteractiveNode then
    TContextEngineInteractiveNode(ANode).SetInteractiveNodeTriggerIntf(
      @NodeAdapterInHere, @NodeAdapterOutHere, @NodeAdapterDestroy,
      @NodeAdapterLoaded, @NodeAdapterProgress)
  else if ANode is TContextEngineInteractiveSubNode then
    TContextEngineInteractiveSubNode(ANode).SetInteractiveSubNodeTriggerIntf(
      @NodeAdapterVisible, @NodeAdapterJump, @NodeAdapterDestroy,
      @NodeAdapterLoaded, @NodeAdapterProgress)
  else if ANode is TContextEngineInteractivePopupBackNode then
    TContextEngineInteractivePopupBackNode(ANode).SetInteractivePopupBackNodeTriggerIntf(
      @NodeAdapterVisible, @NodeAdapterPopupJump, @NodeAdapterDestroy,
      @NodeAdapterLoaded, @NodeAdapterProgress);
end;

procedure TContextScriptRuntime.AttachTask(ATask: TTaskBase;
  AScript: TCompiledScript);
begin
  if ATask is TTaskForTimeClock then
    TTaskForTimeClock(ATask).SetTaskClockTriggerIntf(
      @TaskAdapterTimer, @TaskAdapterGetState, @TaskAdapterFinish,
      @TaskAdapterUnFinish, @TaskAdapterOpen, @TaskAdapterClose,
      @TaskAdapterDestroy, @TaskAdapterLoaded, @TaskAdapterProgress)
  else
    ATask.SetTaskBaseTriggerIntf(
      @TaskAdapterGetState, @TaskAdapterFinish, @TaskAdapterUnFinish,
      @TaskAdapterOpen, @TaskAdapterClose, @TaskAdapterDestroy,
      @TaskAdapterLoaded, @TaskAdapterProgress);
end;

procedure TContextScriptRuntime.AttachNumber(ANM: TNumberModule;
  AScript: TCompiledScript);
begin
  ANM.SetIntf(@NMAdapterDestroy, @NMAdapterLoaded, @NMAdapterClick, @NMAdapterChange);
end;

procedure TContextScriptRuntime.WalkNodeTree(AN: TV2Node; const AP: string);
var
  k: Integer;
  childP, src: string;
  cn: TContextEngineNodeBase;
  c: TCompiledScript;
begin
  if AN = nil then Exit;
  cn := FEngine.RootNode.FromPath(AP);
  if (AN.Script <> nil) and (AN.Script.SymbolName <> '') and (cn <> nil) then
  begin
    FNodeSymbols.Add(string(AN.Script.SymbolName));
    FTaskNames.Add(cn);
  end;
  if (AN.Script <> nil) and (AN.Script.Code.Count > 0) then
  begin
    src := string(AN.Script.Code.Text);
    if Trim(src) <> '' then
    begin
      if cn = nil then
        AddError('core node not found for path: ' + AP)
      else
      begin
        c := AddScript(cskNode, cn, 'node:' + AP, src);
        AttachNode(cn, c);
      end;
    end;
  end;
  for k := 0 to AN.Children.Count - 1 do
  begin
    childP := AP + ':' + IntToStr(TV2Node(AN.Children[k]).ID);
    WalkNodeTree(TV2Node(AN.Children[k]), childP);
  end;
end;

procedure TContextScriptRuntime.WalkTaskTree(AT: TV2Task);
var
  k: Integer;
  ct: TTaskBase;
  src: string;
  c: TCompiledScript;
begin
  if AT = nil then Exit;
  ct := nil;
  if AT.ID <> 0 then
    ct := FEngine.Task.FindID(AT.ID);
  if (AT.Name <> '') and (ct <> nil) then
  begin
    FNodeSymbols.Add(string(AT.Name));
    FTaskNames.Add(ct);
  end;
  if (AT.Script <> nil) and (AT.Script.Code.Count > 0) then
  begin
    src := string(AT.Script.Code.Text);
    if Trim(src) <> '' then
    begin
      if ct = nil then
        AddError('core task not found for id: ' + IntToStr(AT.ID))
      else
      begin
        c := AddScript(cskTask, ct, 'task:' + IntToStr(AT.ID) + ':' + string(AT.Name), src);
        AttachTask(ct, c);
      end;
    end;
  end;
  for k := 0 to AT.Children.Count - 1 do
    WalkTaskTree(TV2Task(AT.Children[k]));
end;

procedure TContextScriptRuntime.Build;
var
  i: Integer;
  nm: TV2Number;
  coreNM: TNumberModule;
  srcText: string;
  cs: TCompiledScript;
begin
  BuildLibraries;
  WalkNodeTree(FProject.Root, '0');
  WalkTaskTree(FProject.TaskRoot);

  { numbers }
  FNumberCache.Clear;
  if FEngine.Number <> nil then
    FEngine.Number.List.GetAsList(FNumberCache);
  for i := 0 to FProject.Numbers.Count - 1 do
  begin
    nm := TV2Number(FProject.Numbers[i]);
    coreNM := FEngine.Number[string(nm.SymbolName)];
    if coreNM = nil then
      coreNM := FEngine.Number[string(nm.Name)];
    if (nm.Script <> nil) and (nm.Script.Code.Count > 0) then
    begin
      srcText := string(nm.Script.Code.Text);
      if Trim(srcText) <> '' then
      begin
        if coreNM <> nil then
        begin
          cs := AddScript(cskNumber, coreNM, 'nm:' + string(nm.SymbolName), srcText);
          AttachNumber(coreNM, cs);
        end
        else
          AddError('core number not found: ' + string(nm.SymbolName));
      end;
    end;
  end;
end;
function TContextScriptRuntime.ExecuteOnScript(AScript: TCompiledScript;
  const AEvent: string; const AArgs: array of Variant; out AResult: Variant): Boolean;
var
  md: TMethodDecl;
  args: TCore_ObjectList;
  res: TRTValue;
  i: Integer;
  prevRT: TContextScriptRuntime;
begin
  Result := False;
  AResult := Null;
  if (AScript = nil) or (not AScript.LoadOk) or (AScript.Engine = nil) or
     (AScript.Engine.Interpreter = nil) then
    Exit;
  md := AScript.Engine.Interpreter.FindMethod(ToVarname(AEvent));
  if md = nil then
    Exit; // procedure not defined - not an error
  { Legacy TextGame scripts allow nested callbacks from the same unit (for
    example a number OnClick handler mutating its own value dispatches
    NMChanged while OnClick is still executing).  Match that behaviour. }
  prevRT := GActiveRuntime;
  GActiveRuntime := Self;
  AScript.Busy := True;
  args := TCore_ObjectList.Create(True);
  try
    try
      for i := 0 to Length(AArgs) - 1 do
        args.Add(TRTValue.Create(AArgs[i]));
      res := AScript.Engine.Interpreter.CallMethod(ToVarname(AEvent), args);
      if AScript.Engine.Interpreter.LastError.Text <> '' then
      begin
        AddError(AScript.Name + '.' + AEvent + ': ' +
          string(AScript.Engine.Interpreter.LastError.Text));
        Result := False;
      end
      else
      begin
        if res <> nil then
        begin
          AResult := res.Value;
          DisposeObject(res);
        end;
        Inc(FExecutedCalls);
        Result := True;
      end;
    except
      on ex: Exception do
      begin
        AddError(AScript.Name + '.' + AEvent + ': exception ' + ex.Message);
        Result := False;
      end;
    end;
  finally
    DisposeObject(args);
    AScript.Busy := False;
    GActiveRuntime := prevRT;
  end;
end;

function TContextScriptRuntime.ExecuteOnTarget(ATarget: TObject;
  const AEvent: string; const AArgs: array of Variant; out AResult: Variant): Boolean;
var
  cs: TCompiledScript;
begin
  cs := FindScriptByTarget(ATarget);
  Result := ExecuteOnScript(cs, AEvent, AArgs, AResult);
end;

function TContextScriptRuntime.RunEventForCallback(ATarget: TObject;
  const AEvent: string; const AArgs: array of Variant; out AResult: Variant): Boolean;
begin
  Result := ExecuteOnTarget(ATarget, AEvent, AArgs, AResult);
end;

initialization
  GHandlers := TContextScriptHostHandlers.Create;

finalization
  GHandlers.Free;
  GHandlers := nil;

end.
