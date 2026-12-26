{ ****************************************************************************** }
{ * Interactive System                                                         * }
{ ****************************************************************************** }
unit Z.ContextEngine.Task;

{$DEFINE FPC_DELPHI_MODE}
{$I ..\Z.Define.inc}

interface

uses SysUtils, Z.Core, Variants, Math,
  Z.DFE, Z.ListEngine, Z.Status, Z.PascalStrings, Z.UPascalStrings;

type
  TTaskBase = class;

  TTaskBaseClass = class of TTaskBase;

  TTaskState = (tsOpened, tsFinished);
  TTaskStates = set of TTaskState;

  TTaskNotifyProc = procedure(Sender: TTaskBase) of object;

  TTaskInternalInitedState = (tiisInstalled, tiisLoaded);
  TTaskInternalInitedStates = set of TTaskInternalInitedState;

  TTaskEvent = procedure();
  TTaskStateEvent = procedure(ID: Integer);
  TTaskProgressEvent = procedure(deltaTime: Double);

  TTaskBase = class(TCore_Persistent_Intermediate)
  protected
    FOwner: TTaskBase;
    FList: TCore_ListForObj;
    FID: Integer;
    FVisible, FExtracted, FSilence: Boolean;
    FName, FText, FFlag: SystemString;
    FDescription: TCore_Strings;
    FStates: TTaskStates;
    FLog: TCore_Strings;
    FUserVariants: THashVariantList;
    FData: Pointer;
    FStateInformation: SystemString;
    FInternalInitedStates: TTaskInternalInitedStates;

    FOnExternalGetStateInformation: TTaskEvent;
    FOnExternalFinish: TTaskStateEvent;
    FOnExternalUnFinish: TTaskStateEvent;
    FOnExternalOpen: TTaskStateEvent;
    FOnExternalClose: TTaskStateEvent;
    FOnExternalDestroy: TTaskEvent;
    FOnExternalLoaded: TTaskEvent;
    FOnExternalProgress: TTaskProgressEvent;

    FOnFinish: TTaskNotifyProc;
    FOnUnFinish: TTaskNotifyProc;
    FOnOpen: TTaskNotifyProc;
    FOnClose: TTaskNotifyProc;

    function GetItems(index: Integer): TTaskBase;

    procedure RootFinishNotify(Trigger: TTaskBase);
    procedure RootUnFinishNotify(Trigger: TTaskBase);
    procedure RootOpenNotify(Trigger: TTaskBase);
    procedure RootCloseNotify(Trigger: TTaskBase);

    procedure GetStateInformation(const Value: SystemString);
  public
    constructor Create(AOwner: TTaskBase); virtual;
    destructor Destroy; override;

    procedure SetTaskBaseTriggerIntf(
      AExternalGetStateInformation: TTaskEvent;
      AExternalFinish: TTaskStateEvent;
      AExternalUnFinish: TTaskStateEvent;
      AExternalOpen: TTaskStateEvent;
      AExternalClose: TTaskStateEvent;
      AExternalDestroy: TTaskEvent;
      AExternalLoaded: TTaskEvent;
      AExternalProgress: TTaskProgressEvent);

    procedure MoveToUp(index: Integer);
    procedure MoveToDown(index: Integer);
    procedure MoveUp;
    procedure MoveDown;
    procedure MoveTo(t: TTaskBase);
    function IsInheritedWithParent(t: TTaskBase): Boolean;

    function Add(v: TTaskBase): Integer;
    function AddClass(v: TTaskBaseClass): TTaskBase;
    procedure Delete(idx: Integer);
    procedure Clear;
    function Count: Integer;
    function Exists(v: TTaskBase; includeAllChildren: Boolean): Boolean;
    function ExistsID(AID: Integer): Boolean;
    function FindID(AID: Integer): TTaskBase;
    function GetIndex(v: TTaskBase): Integer;
    function Owner: TTaskBase;
    function ROOT: TTaskBase;
    property Items[index: Integer]: TTaskBase read GetItems; default;

    function GetUnfinishedTask: TTaskBase; virtual;
    function AllChildrenFinished: Boolean; virtual;
    function IsFinished: Boolean; virtual;
    procedure Finish; virtual;
    function IsUnFinish: Boolean;
    procedure UnFinish; virtual;
    function IsOpened: Boolean; virtual;
    procedure Open; virtual;
    function IsClose: Boolean;
    procedure Close; virtual;
    procedure Progress(deltaTime: Double); virtual;

    procedure DoFinish(Trigger: TTaskBase); virtual;
    procedure DoUnFinish(Trigger: TTaskBase); virtual;
    procedure DoOpen(Trigger: TTaskBase); virtual;
    procedure DoClose(Trigger: TTaskBase); virtual;

    procedure Install;
    procedure FullInstall;
    procedure Loaded;
    procedure FullLoaded;

    procedure SaveToDataFrame(DataFrame: TDFE); virtual;
    procedure LoadFromDataFrame(DataFrame: TDFE); virtual;

    function PercentageProgress: Byte; virtual;

    property ID: Integer read FID;

    property Visible: Boolean read FVisible write FVisible;
    property Extracted: Boolean read FExtracted write FExtracted;
    property Silence: Boolean read FSilence write FSilence;

    property Name: SystemString read FName write FName;
    property Text: SystemString read FText write FText;
    property flag: SystemString read FFlag write FFlag;
    property Description: TCore_Strings read FDescription;
    property States: TTaskStates read FStates write FStates;
    property Log: TCore_Strings read FLog;
    property UserVariants: THashVariantList read FUserVariants;
    property Data: Pointer read FData write FData;
    property StateInformation: SystemString read FStateInformation write GetStateInformation;

    property OnFinish: TTaskNotifyProc read FOnFinish write FOnFinish;
    property OnUnFinish: TTaskNotifyProc read FOnUnFinish write FOnUnFinish;
    property OnOpen: TTaskNotifyProc read FOnOpen write FOnOpen;
    property OnClose: TTaskNotifyProc read FOnClose write FOnClose;

    property InternalInitedStates: TTaskInternalInitedStates read FInternalInitedStates;
  end;

  TTaskForTimeClock = class(TTaskBase)
  private
    procedure SetEnabled(const Value: Boolean);
  protected
    FOnExternalTimer: TTaskEvent;
    FEnabledTimer: Boolean;
    FTriggerCycle: Double;

    FUsedTime: Double;
  public
    constructor Create(AOwner: TTaskBase); override;
    destructor Destroy; override;

    procedure SetTaskClockTriggerIntf(
      AExternalTimer: TTaskEvent;
      AExternalGetStateInformation: TTaskEvent;
      AExternalFinish: TTaskStateEvent;
      AExternalUnFinish: TTaskStateEvent;
      AExternalOpen: TTaskStateEvent;
      AExternalClose: TTaskStateEvent;
      AExternalDestroy: TTaskEvent;
      AExternalLoaded: TTaskEvent;
      AExternalProgress: TTaskProgressEvent);

    procedure Progress(deltaTime: Double); override;

    function PercentageProgress: Byte; override;
    function CompletedProgress: Double;
    procedure ResetProgressState;

    procedure SaveToDataFrame(DataFrame: TDFE); override;
    procedure LoadFromDataFrame(DataFrame: TDFE); override;

    property EnabledTimer: Boolean read FEnabledTimer write FEnabledTimer;
    property TriggerCycle: Double read FTriggerCycle write FTriggerCycle;
  end;

  TReistedTaskEngineClassStruct = record
    TaskEngineClass: TTaskBaseClass;
    Name: SystemString;
  end;

  PReistedTaskEngineClassStruct = ^TReistedTaskEngineClassStruct;

function RegistedTaskEngineClassList: TCore_List;
procedure RegisterTaskEngineClass(cName: SystemString; TaskEngineClass: TTaskBaseClass); overload;
function GetTaskEngineClassFromName(cName: SystemString): PReistedTaskEngineClassStruct;
function GetTaskEngineClassRegistedName(TaskEngineClass: TClass): SystemString;

function BuildTaskFromCompiledStream(const stream: TCore_Stream): TTaskBase;

procedure SaveTaskState(RootTask: TTaskBase; output: TCore_Stream);
procedure LoadTaskState(RootTask: TTaskBase; stream: TCore_Stream);

var
  OnTaskInitedStateChange: TTaskNotifyProc;

function GetTaskTotal(const t: TTaskBase): Integer;

implementation

uses Z.ContextEngine.Callback;

function GetTaskTotal(const t: TTaskBase): Integer;
var
  i: Integer;
begin
  Result := t.Count;
  for i := 0 to t.Count - 1 do
      Result := Result + GetTaskTotal(t[i]);
end;

var
  _RegistedTaskEngineClassList: TCore_List = nil;

function RegistedTaskEngineClassList: TCore_List;
begin
  if _RegistedTaskEngineClassList = nil then
      _RegistedTaskEngineClassList := TCore_List.Create;
  Result := _RegistedTaskEngineClassList;
end;

procedure _ClearRegistedTaskEngineClassList;
var
  i: Integer;
  p: PReistedTaskEngineClassStruct;
begin
  if RegistedTaskEngineClassList.Count > 0 then
    for i := 0 to _RegistedTaskEngineClassList.Count - 1 do
      begin
        p := _RegistedTaskEngineClassList[i];
        Dispose(p);
      end;
  DisposeObject(_RegistedTaskEngineClassList);
  _RegistedTaskEngineClassList := nil;
end;

procedure RegisterTaskEngineClass(cName: SystemString; TaskEngineClass: TTaskBaseClass);
var
  p: PReistedTaskEngineClassStruct;
begin
  Assert(GetTaskEngineClassFromName(cName) = nil, Format('%s already registed!', [cName]));
  new(p);
  p^.Name := cName;
  p^.TaskEngineClass := TaskEngineClass;
  RegistedTaskEngineClassList.Add(p);
  // Classes.RegisterClass(TaskEngineClass);
end;

function GetTaskEngineClassFromName(cName: SystemString): PReistedTaskEngineClassStruct;
var
  i: Integer;
  p: PReistedTaskEngineClassStruct;
begin
  Result := nil;
  if RegistedTaskEngineClassList.Count > 0 then
    for i := 0 to _RegistedTaskEngineClassList.Count - 1 do
      begin
        p := _RegistedTaskEngineClassList[i];

        if SameText(p^.Name, cName) then
            Exit(p);
      end;
end;

function GetTaskEngineClassRegistedName(TaskEngineClass: TClass): SystemString;
var
  i: Integer;
  p: PReistedTaskEngineClassStruct;
begin
  Result := '';
  if RegistedTaskEngineClassList.Count > 0 then
    for i := 0 to _RegistedTaskEngineClassList.Count - 1 do
      begin
        p := _RegistedTaskEngineClassList[i];
        if p^.TaskEngineClass = TaskEngineClass then
            Exit(p^.Name);
      end;
  Assert(False, Format('%s not registed!', [TaskEngineClass.ClassName]));
end;

function BuildTaskFromCompiledStream(const stream: TCore_Stream): TTaskBase;
  function __LoadTask(const AOwnerTask: TTaskBase; const df: TDFE): TTaskBase;
  var
    clName: SystemString;
    cnt, i: Integer;
    p: PReistedTaskEngineClassStruct;
    subdf: TDFE;
  begin
    clName := df.Reader.ReadString;
    cnt := df.Reader.ReadInteger;

    p := GetTaskEngineClassFromName(clName);
    Assert(p <> nil, 'bad task compiled format!');

    Result := p^.TaskEngineClass.Create(AOwnerTask);
    Assert(Result <> nil, 'bad create task class');

    if AOwnerTask <> nil then
        AOwnerTask.FList.Add(Result);

    Result.LoadFromDataFrame(df);

    subdf := TDFE.Create;
    for i := 0 to cnt - 1 do
      begin
        df.Reader.ReadDataFrame(subdf);
        subdf.Reader.index := 0;
        __LoadTask(Result, subdf);
        subdf.Clear;
      end;
    DisposeObject(subdf);
  end;

var
  tmpdf: TDFE;
  n: TTaskBase;
begin
  tmpdf := TDFE.Create;
  tmpdf.DecodeFrom(stream);
  n := __LoadTask(nil, tmpdf);
  DisposeObject(tmpdf);
  Result := n;
end;

procedure SaveTaskState(RootTask: TTaskBase; output: TCore_Stream);

  procedure __SaveTask(df: TDFE; n: TTaskBase);
  var
    subdf: TDFE;
    i: Integer;
  begin
    df.WriteString(GetTaskEngineClassRegistedName(n.ClassType));
    df.WriteInteger(n.Count);
    df.WriteInteger(n.ID);
    n.SaveToDataFrame(df);

    for i := 0 to n.Count - 1 do
      begin
        subdf := TDFE.Create;
        __SaveTask(subdf, n[i]);
        df.WriteDataFrame(subdf);
        DisposeObject(subdf);
      end;
  end;

var
  df: TDFE;
begin
  df := TDFE.Create;

  __SaveTask(df, RootTask);

  df.EncodeTo(output);
  DisposeObject(df);
end;

procedure LoadTaskState(RootTask: TTaskBase; stream: TCore_Stream);
  procedure __LoadTask(const AOwnerTask: TTaskBase; const df: TDFE);
  var
    clName: SystemString;
    cnt, ID, i: Integer;
    p: PReistedTaskEngineClassStruct;
    subdf: TDFE;
  begin
    clName := df.Reader.ReadString;
    cnt := df.Reader.ReadInteger;
    ID := df.Reader.ReadInteger;

    p := GetTaskEngineClassFromName(clName);
    Assert(p <> nil, 'bad task compiled format!');
    Assert(AOwnerTask.ClassType = p^.TaskEngineClass, 'bad create task class');
    Assert(ID = AOwnerTask.ID, 'bad task state id');
    Assert(cnt = AOwnerTask.Count, 'bad children task index');

    AOwnerTask.LoadFromDataFrame(df);

    subdf := TDFE.Create;
    for i := 0 to AOwnerTask.Count - 1 do
      begin
        df.Reader.ReadDataFrame(subdf);
        subdf.Reader.index := 0;
        __LoadTask(AOwnerTask[i], subdf);
        subdf.Clear;
      end;
    DisposeObject(subdf);
  end;

var
  tmpdf: TDFE;
begin
  tmpdf := TDFE.Create;
  tmpdf.DecodeFrom(stream);
  __LoadTask(RootTask, tmpdf);
  DisposeObject(tmpdf);
end;

function TTaskBase.GetItems(index: Integer): TTaskBase;
begin
  Result := FList[index] as TTaskBase;
end;

procedure TTaskBase.RootFinishNotify(Trigger: TTaskBase);
  procedure _CallNotify(t: TTaskBase);
  var
    i: Integer;
  begin
    t.DoFinish(Trigger);
    for i := 0 to t.Count - 1 do
        _CallNotify(t[i]);
  end;

begin
  _CallNotify(ROOT);
  if Assigned(FOnFinish) then
      FOnFinish(Trigger);
end;

procedure TTaskBase.RootUnFinishNotify(Trigger: TTaskBase);
  procedure _CallNotify(t: TTaskBase);
  var
    i: Integer;
  begin
    t.DoUnFinish(Trigger);
    for i := 0 to t.Count - 1 do
        _CallNotify(t[i]);
  end;

begin
  _CallNotify(ROOT);
  if Assigned(FOnUnFinish) then
      FOnUnFinish(Trigger);
end;

procedure TTaskBase.RootOpenNotify(Trigger: TTaskBase);
  procedure _CallNotify(t: TTaskBase);
  var
    i: Integer;
  begin
    t.DoOpen(Trigger);
    for i := 0 to t.Count - 1 do
        _CallNotify(t[i]);
  end;

begin
  _CallNotify(ROOT);
  if Assigned(FOnOpen) then
      FOnOpen(Trigger);
end;

procedure TTaskBase.RootCloseNotify(Trigger: TTaskBase);
  procedure _CallNotify(t: TTaskBase);
  var
    i: Integer;
  begin
    t.DoClose(Trigger);
    for i := 0 to t.Count - 1 do
        _CallNotify(t[i]);
  end;

begin
  _CallNotify(ROOT);
  if Assigned(FOnClose) then
      FOnClose(Trigger);
end;

procedure TTaskBase.GetStateInformation(const Value: SystemString);
var
  OldCtx: TObject;
begin
  if Assigned(FOnExternalGetStateInformation) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnExternalGetStateInformation;
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
  FStateInformation := Value;
end;

constructor TTaskBase.Create(AOwner: TTaskBase);
begin
  inherited Create;
  FOwner := AOwner;
  FList := TCore_ListForObj.Create;
  FID := 0;
  FVisible := True;
  FExtracted := False;
  FSilence := False;
  FName := '';
  FText := '';
  FFlag := '';
  FDescription := TCore_StringList.Create;
  FStates := [];
  FLog := TCore_StringList.Create;
  FUserVariants := THashVariantList.Create;
  FData := nil;
  FStateInformation := '';
  FInternalInitedStates := [];

  FOnExternalGetStateInformation := nil;
  FOnExternalFinish := nil;
  FOnExternalUnFinish := nil;
  FOnExternalOpen := nil;
  FOnExternalClose := nil;
  FOnExternalDestroy := nil;
  FOnExternalLoaded := nil;
  FOnExternalProgress := nil;

  FOnFinish := nil;
  FOnUnFinish := nil;
  FOnOpen := nil;
  FOnClose := nil;
end;

destructor TTaskBase.Destroy;
var
  i: Integer;
  OldCtx: TObject;
begin
  if Assigned(FOnExternalDestroy) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnExternalDestroy;
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;

  if FOwner <> nil then
    begin
      i := 0;
      while i < FOwner.FList.Count do
        begin
          if FOwner.FList[i] = Self then
              FOwner.FList.Delete(i)
          else
              inc(i);
        end;
    end;

  Clear;

  DisposeObject(FLog);
  DisposeObject(FUserVariants);
  DisposeObject(FList);
  DisposeObject(FDescription);
  inherited Destroy;
end;

procedure TTaskBase.SetTaskBaseTriggerIntf(
  AExternalGetStateInformation: TTaskEvent;
  AExternalFinish: TTaskStateEvent;
  AExternalUnFinish: TTaskStateEvent;
  AExternalOpen: TTaskStateEvent;
  AExternalClose: TTaskStateEvent;
  AExternalDestroy: TTaskEvent;
  AExternalLoaded: TTaskEvent;
  AExternalProgress: TTaskProgressEvent);
begin
  FOnExternalGetStateInformation := AExternalGetStateInformation;
  FOnExternalFinish := AExternalFinish;
  FOnExternalUnFinish := AExternalUnFinish;
  FOnExternalOpen := AExternalOpen;
  FOnExternalClose := AExternalClose;
  FOnExternalDestroy := AExternalDestroy;
  FOnExternalLoaded := AExternalLoaded;
  FOnExternalProgress := AExternalProgress;
end;

procedure TTaskBase.MoveToUp(index: Integer);
begin
  if index > 0 then
      FList.Move(index, index - 1);
end;

procedure TTaskBase.MoveToDown(index: Integer);
begin
  if index < Count - 1 then
      FList.Move(index, index + 1);
end;

procedure TTaskBase.MoveUp;
begin
  if FOwner <> nil then
      FOwner.MoveToUp(FOwner.GetIndex(Self));
end;

procedure TTaskBase.MoveDown;
begin
  if FOwner <> nil then
      FOwner.MoveToDown(FOwner.GetIndex(Self));
end;

procedure TTaskBase.MoveTo(t: TTaskBase);
var
  AID: Integer;
  i: Integer;
begin
  AID := 1;
  while ExistsID(AID) do
      inc(AID);
  FID := AID;

  if FOwner <> nil then
    begin
      i := 0;
      while i < FOwner.FList.Count do
        begin
          if FOwner.FList[i] = Self then
              FOwner.FList.Delete(i)
          else
              inc(i);
        end;
    end;

  t.FList.Add(Self);
  FOwner := t;
end;

function TTaskBase.IsInheritedWithParent(t: TTaskBase): Boolean;
var
  n: TTaskBase;
begin
  Result := False;
  n := Self;

  if n = t then
    begin
      Result := True;
      Exit;
    end;

  while n.Owner <> nil do
    begin
      n := n.Owner;
      if n = t then
        begin
          Result := True;
          Break;
        end;
    end;
end;

function TTaskBase.Add(v: TTaskBase): Integer;
var
  AID: Integer;
begin
  AID := 1;
  while ExistsID(AID) do
      inc(AID);
  v.FID := AID;
  Result := FList.Add(v);
end;

function TTaskBase.AddClass(v: TTaskBaseClass): TTaskBase;
begin
  Result := v.Create(Self);
  Add(Result);
end;

procedure TTaskBase.Delete(idx: Integer);
begin
  try
      DisposeObject(TTaskBase(FList[idx]));
  except
  end;
end;

procedure TTaskBase.Clear;
begin
  while Count > 0 do
      DisposeObject(Items[0]);
end;

function TTaskBase.Count: Integer;
begin
  Result := FList.Count;
end;

function TTaskBase.Exists(v: TTaskBase; includeAllChildren: Boolean): Boolean;
var
  i: Integer;
begin
  Result := True;

  for i := 0 to Count - 1 do
    if Items[i] = v then
        Exit;

  if includeAllChildren then
    for i := 0 to Count - 1 do
      if Items[i].Exists(v, includeAllChildren) then
          Exit;

  Result := False;
end;

function TTaskBase.ExistsID(AID: Integer): Boolean;
  function ___ExistsID(t: TTaskBase; AID: Integer): Boolean;
  var
    i: Integer;
  begin
    if t.FID = AID then
        Result := True
    else
      begin
        Result := False;
        for i := 0 to t.Count - 1 do
          begin
            Result := ___ExistsID(t.Items[i], AID);
            if Result then
                Break;
          end;
      end;
  end;

begin
  Result := ___ExistsID(ROOT, AID);
end;

function TTaskBase.FindID(AID: Integer): TTaskBase;
  function ___FindID(t: TTaskBase; AID: Integer): TTaskBase;
  var
    i: Integer;
  begin
    if t.FID = AID then
        Result := t
    else
      begin
        Result := nil;
        for i := 0 to t.Count - 1 do
          begin
            Result := ___FindID(t.Items[i], AID);
            if Result <> nil then
                Break;
          end;
      end;
  end;

begin
  Result := ___FindID(ROOT, AID);
end;

function TTaskBase.GetIndex(v: TTaskBase): Integer;
var
  i: Integer;
begin
  for i := 0 to Count - 1 do
    if Items[i] = v then
        Exit(i);

  Result := -1;
end;

function TTaskBase.Owner: TTaskBase;
begin
  Result := FOwner;
end;

function TTaskBase.ROOT: TTaskBase;
begin
  Result := Self;
  while Result.Owner <> nil do
      Result := Result.Owner;
end;

function TTaskBase.GetUnfinishedTask: TTaskBase;
var
  i: Integer;
begin
  for i := 0 to Count - 1 do
    begin
      Result := Items[i].GetUnfinishedTask;
      if Result <> nil then
          Exit;
    end;
  if not(tsFinished in FStates) then
      Result := Self
  else
      Result := nil;
end;

function TTaskBase.AllChildrenFinished: Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := 0 to Count - 1 do
    if not(tsFinished in Items[i].FStates) then
        Exit
    else if not Items[i].AllChildrenFinished then
        Exit;
  Result := True;
end;

function TTaskBase.IsFinished: Boolean;
begin
  Result := tsFinished in FStates;
end;

procedure TTaskBase.Finish;
begin
  if not IsFinished then
    begin
      FStates := FStates + [tsFinished];
      RootFinishNotify(Self);
      FStates := FStates - [tsOpened];
    end;
end;

function TTaskBase.IsUnFinish: Boolean;
begin
  Result := not IsFinished;
end;

procedure TTaskBase.UnFinish;
begin
  if IsFinished then
    begin
      FStates := FStates - [tsFinished];
      RootUnFinishNotify(Self);
      FStates := FStates + [tsOpened];
    end;
end;

function TTaskBase.IsOpened: Boolean;
begin
  Result := tsOpened in FStates;
end;

procedure TTaskBase.Open;
begin
  if not IsOpened then
    begin
      FStates := FStates + [tsOpened];
      RootOpenNotify(Self);
      FStates := FStates - [tsFinished];
    end;
end;

function TTaskBase.IsClose: Boolean;
begin
  Result := not IsOpened;
end;

procedure TTaskBase.Close;
begin
  if IsOpened then
    begin
      FStates := FStates - [tsOpened];
      RootCloseNotify(Self);
      FStates := FStates + [tsFinished];
    end;
end;

procedure TTaskBase.Progress(deltaTime: Double);
var
  i: Integer;
  OldCtx: TObject;
begin
  for i := 0 to Count - 1 do
    begin
      try
          Items[i].Progress(deltaTime);
      except
      end;
    end;
  if (IsOpened) and (not IsFinished) and (Assigned(FOnExternalProgress)) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnExternalProgress(deltaTime);
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
end;

procedure TTaskBase.DoFinish(Trigger: TTaskBase);
var
  OldCtx: TObject;
begin
  if Assigned(FOnExternalFinish) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnExternalFinish(Trigger.ID);
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
end;

procedure TTaskBase.DoUnFinish(Trigger: TTaskBase);
var
  OldCtx: TObject;
begin
  if Assigned(FOnExternalUnFinish) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnExternalUnFinish(Trigger.ID);
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
end;

procedure TTaskBase.DoOpen(Trigger: TTaskBase);
var
  OldCtx: TObject;
begin
  if Assigned(FOnExternalOpen) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnExternalOpen(Trigger.ID);
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
end;

procedure TTaskBase.DoClose(Trigger: TTaskBase);
var
  OldCtx: TObject;
begin
  if Assigned(FOnExternalClose) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnExternalClose(Trigger.ID);
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
end;

procedure TTaskBase.Install;
begin
  FInternalInitedStates := FInternalInitedStates + [tiisInstalled];

  if Assigned(OnTaskInitedStateChange) then
      OnTaskInitedStateChange(Self);
end;

procedure TTaskBase.FullInstall;
  procedure _Install(n: TTaskBase);
  var
    i: Integer;
  begin
    try
        n.Install;
    except
    end;
    for i := 0 to n.Count - 1 do
        _Install(n.Items[i]);
  end;

begin
  _Install(Self);
end;

procedure TTaskBase.Loaded;
var
  OldCtx: TObject;
begin
  FInternalInitedStates := FInternalInitedStates + [tiisLoaded];

  if Assigned(FOnExternalLoaded) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnExternalLoaded;
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;

  if Assigned(OnTaskInitedStateChange) then
      OnTaskInitedStateChange(Self);
end;

procedure TTaskBase.FullLoaded;
  procedure _Loaded(n: TTaskBase);
  var
    i: Integer;
  begin
    try
        n.Loaded;
    except
    end;
    for i := 0 to n.Count - 1 do
        _Loaded(n.Items[i]);
  end;

begin
  _Loaded(Self);
end;

procedure TTaskBase.SaveToDataFrame(DataFrame: TDFE);
var
  i: Integer;
begin
  DataFrame.WriteInteger(FID);
  DataFrame.WriteBool(FVisible);
  DataFrame.WriteBool(FExtracted);
  DataFrame.WriteBool(FSilence);
  DataFrame.WriteString(FName);
  DataFrame.WriteString(FFlag);
  DataFrame.WriteString(FText);
  DataFrame.WriteStrings(FDescription);
  DataFrame.WriteString(FStateInformation);

  for i := Integer(low(TTaskState)) to Integer(high(TTaskState)) do
      DataFrame.WriteBool(TTaskState(i) in FStates);

  DataFrame.WriteStrings(FLog);
  DataFrame.WriteVariantList(FUserVariants);
end;

procedure TTaskBase.LoadFromDataFrame(DataFrame: TDFE);
var
  i: Integer;
begin
  FID := DataFrame.Reader.ReadInteger;
  FVisible := DataFrame.Reader.ReadBool;
  FExtracted := DataFrame.Reader.ReadBool;
  FSilence := DataFrame.Reader.ReadBool;
  FName := DataFrame.Reader.ReadString;
  FFlag := DataFrame.Reader.ReadString;
  FText := DataFrame.Reader.ReadString;
  DataFrame.Reader.ReadStrings(FDescription);
  FStateInformation := DataFrame.Reader.ReadString;

  FStates := [];
  for i := Integer(low(TTaskState)) to Integer(high(TTaskState)) do
    if DataFrame.Reader.ReadBool then
        FStates := FStates + [TTaskState(i)];

  FLog.Clear;
  DataFrame.Reader.ReadStrings(FLog);

  FUserVariants.Clear;
  DataFrame.Reader.ReadVariantList(FUserVariants);
end;

function TTaskBase.PercentageProgress: Byte;
begin
  if IsFinished then
      Result := 100
  else
      Result := 0;
end;

procedure TTaskForTimeClock.SetEnabled(const Value: Boolean);
begin
  FEnabledTimer := Value;
  FUsedTime := 0;
end;

constructor TTaskForTimeClock.Create(AOwner: TTaskBase);
begin
  inherited Create(AOwner);
  FOnExternalTimer := nil;
  FEnabledTimer := False;
  FTriggerCycle := 1;

  FUsedTime := 0;
end;

destructor TTaskForTimeClock.Destroy;
begin
  inherited Destroy;
end;

procedure TTaskForTimeClock.SetTaskClockTriggerIntf(
  AExternalTimer: TTaskEvent;
  AExternalGetStateInformation: TTaskEvent;
  AExternalFinish: TTaskStateEvent;
  AExternalUnFinish: TTaskStateEvent;
  AExternalOpen: TTaskStateEvent;
  AExternalClose: TTaskStateEvent;
  AExternalDestroy: TTaskEvent;
  AExternalLoaded: TTaskEvent;
  AExternalProgress: TTaskProgressEvent);
begin
  FOnExternalTimer := AExternalTimer;
  FOnExternalGetStateInformation := AExternalGetStateInformation;
  FOnExternalFinish := AExternalFinish;
  FOnExternalUnFinish := AExternalUnFinish;
  FOnExternalOpen := AExternalOpen;
  FOnExternalClose := AExternalClose;
  FOnExternalDestroy := AExternalDestroy;
  FOnExternalLoaded := AExternalLoaded;
  FOnExternalProgress := AExternalProgress;
end;

procedure TTaskForTimeClock.Progress(deltaTime: Double);
var
  OldCtx: TObject;
begin
  inherited Progress(deltaTime);
  if (FEnabledTimer) and (IsOpened) then
    begin
      FUsedTime := FUsedTime + deltaTime;
      while FUsedTime > FTriggerCycle do
        begin
          FUsedTime := FUsedTime - FTriggerCycle;
          if Assigned(FOnExternalTimer) then
            begin
              OldCtx := SaveCallbackContext(Self);
              try
                try
                    FOnExternalTimer;
                except
                end;
              finally
                RestoreCallbackContext(OldCtx);
              end;
            end;
        end;
    end;
end;

function TTaskForTimeClock.PercentageProgress: Byte;
begin
  Result := Trunc((FUsedTime) * 100.0 / FTriggerCycle);
  if Result > 100 then
      Result := 100;
end;

function TTaskForTimeClock.CompletedProgress: Double;
begin
  Result := FUsedTime / FTriggerCycle;
  if Result > 1.0 then
      Result := 1.0;
end;

procedure TTaskForTimeClock.ResetProgressState;
begin
  FUsedTime := 0;
end;

procedure TTaskForTimeClock.SaveToDataFrame(DataFrame: TDFE);
begin
  inherited SaveToDataFrame(DataFrame);
  DataFrame.WriteBool(FEnabledTimer);
  DataFrame.WriteDouble(FTriggerCycle);
  DataFrame.WriteDouble(FUsedTime);
end;

procedure TTaskForTimeClock.LoadFromDataFrame(DataFrame: TDFE);
begin
  inherited LoadFromDataFrame(DataFrame);
  FEnabledTimer := DataFrame.Reader.ReadBool;
  FTriggerCycle := DataFrame.Reader.ReadDouble;
  FUsedTime := DataFrame.Reader.ReadDouble;
end;

initialization

RegisterTaskEngineClass('!Base', TTaskBase);
RegisterTaskEngineClass('ClockTimeBase', TTaskForTimeClock);

OnTaskInitedStateChange := nil;

finalization

_ClearRegistedTaskEngineClassList;

end.
