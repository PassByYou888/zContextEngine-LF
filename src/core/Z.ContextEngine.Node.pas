{ ****************************************************************************** }
{ * Interactive System                                                         * }
{ ****************************************************************************** }
unit Z.ContextEngine.Node;

{$DEFINE FPC_DELPHI_MODE}
{$I ..\Z.Define.inc}

interface

uses SysUtils, Z.Core, Variants, Z.DFE, Z.ListEngine,
  Z.PascalStrings, Z.UPascalStrings;

type
  TContextEngineNodeBase = class;

  TContextEngineNodeBaseClass = class of TContextEngineNodeBase;

  TContextNodeInternalInitedState = (cnisInstalled, cnisLoaded);
  TContextNodeInternalInitedStates = set of TContextNodeInternalInitedState;

  TNodeInitedStateChange = procedure(Node: TContextEngineNodeBase) of object;

  TNodeEvent = procedure();
  TNodeProgressEvent = procedure(deltaTime: Double);

  TContextEngineNodeBase = class(TCore_Persistent_Intermediate)
  protected
    FList: TCore_ListForObj;
    FOwner: TContextEngineNodeBase;
    FID: Integer;
    FText: SystemString;
    FClickCounter: Cardinal;
    FData: Pointer;

    FOnDestroy, FOnLoaded: TNodeEvent;
    FOnProgress: TNodeProgressEvent;

    FPushStateList: TCore_ListForObj;
    FFirstOpenState, FLastLoadState: TDFE;

    FUserObjects: THashObjectList;
    FUserVariants: THashVariantList;

    FInternalInitedStates: TContextNodeInternalInitedStates;
    FAcceptProgress: Boolean;

    function GetItems(index: Integer): TContextEngineNodeBase; virtual;
    function GetItemsID(AID: Integer): TContextEngineNodeBase; virtual;
  public
    constructor Create(AOwner: TContextEngineNodeBase); virtual;
    destructor Destroy; override;

    property Text: SystemString read FText write FText;
    property ClickCounter: Cardinal read FClickCounter write FClickCounter;
    function ROOT: TContextEngineNodeBase;
    function Path: SystemString;
    function FromPath(ph: SystemString): TContextEngineNodeBase;
    function TranslationPath(ph: SystemString): SystemString;

    function GetRegistedName: SystemString;

    function NewNode(NC: TContextEngineNodeBaseClass): TContextEngineNodeBase;
    procedure Add(n: TContextEngineNodeBase);
    procedure Delete(idx: Integer);
    function Count: Integer;
    procedure Clear;

    procedure Progress(deltaTime: Double); virtual;

    procedure LoadFromCompiledDataFrame(DataFrame: TDFE); virtual;

    procedure SaveState(DataFrame: TDFE); virtual;
    procedure LoadState(DataFrame: TDFE); virtual;

    procedure PushState;
    procedure PopState;
    procedure ReductionToFirstOpenState;
    procedure ReductionToLastLoadState;

    procedure Install; virtual;
    procedure FullInstall;

    procedure Loaded;
    procedure FullLoaded;

    property Items[index: Integer]: TContextEngineNodeBase read GetItems; default;
    property ItemsID[AID: Integer]: TContextEngineNodeBase read GetItemsID;

    function ID: Integer;
    function Owner: TContextEngineNodeBase;

    function UserObjects: THashObjectList;
    function UserVariants: THashVariantList;

    property Data: Pointer read FData write FData;

    property AcceptProgress: Boolean read FAcceptProgress write FAcceptProgress;
    procedure ResetAcceptProgressState(v: Boolean);

    property InternalInitedStates: TContextNodeInternalInitedStates read FInternalInitedStates;
  end;

  TContextEngineNode = class(TContextEngineNodeBase)
  end;

  TContextEngineNodeRoot = class(TContextEngineNodeBase)
  protected
    FEntryInteractiveNode: SystemString;
  public
    constructor Create(AOwner: TContextEngineNodeBase); override;
    destructor Destroy; override;

    procedure LoadFromCompiledDataFrame(DataFrame: TDFE); override;

    procedure SetNodeRootTriggerIntf(ADestroy, ALoaded: TNodeEvent; AProgress: TNodeProgressEvent);

    property EntryInteractiveNode: SystemString read FEntryInteractiveNode write FEntryInteractiveNode;
  end;

  TReistedEngineContextClassStruct = record
    EngineContextClass: TContextEngineNodeBaseClass;
    Name: SystemString;
  end;

  PReistedEngineContextClassStruct = ^TReistedEngineContextClassStruct;

function RegistedEngineContextClassList: TCore_List;
procedure RegisterEngineContextClass(cName: SystemString; EngineContextClass: TContextEngineNodeBaseClass); overload;
function GetEngineContextClassFromName(cName: SystemString): PReistedEngineContextClassStruct;
function GetEngineContextClassRegistedName(EngineContextClass: TClass): SystemString;

function BuildNodeContextFromCompiledStream(const stream: TCore_Stream): TContextEngineNodeBase;

procedure SaveNodeContextState(output: TCore_Stream; RootNode: TContextEngineNodeBase);
procedure LoadNodeContextState(stream: TCore_Stream; RootNode: TContextEngineNodeBase);

var
  OnNodeInitedStateChange: TNodeInitedStateChange;

function GetNodeTotal(const n: TContextEngineNodeBase): Integer;

implementation

uses Z.UnicodeMixedLib, Z.Status, Z.ContextEngine.Callback;

function GetNodeTotal(const n: TContextEngineNodeBase): Integer;
var
  i: Integer;
begin
  Result := n.Count;
  for i := 0 to n.Count - 1 do
      Result := Result + GetNodeTotal(n[i]);
end;

var
  _RegistedEngineContextClassList: TCore_List = nil;

function RegistedEngineContextClassList: TCore_List;
begin
  if _RegistedEngineContextClassList = nil then
      _RegistedEngineContextClassList := TCore_List.Create;
  Result := _RegistedEngineContextClassList;
end;

procedure _ClearRegistedEngineContextClassList;
var
  i: Integer;
  p: PReistedEngineContextClassStruct;
begin
  if RegistedEngineContextClassList.Count > 0 then
    for i := 0 to _RegistedEngineContextClassList.Count - 1 do
      begin
        p := _RegistedEngineContextClassList[i];
        Dispose(p);
      end;
  DisposeObject(_RegistedEngineContextClassList);
  _RegistedEngineContextClassList := nil;
end;

procedure RegisterEngineContextClass(cName: SystemString; EngineContextClass: TContextEngineNodeBaseClass);
var
  p: PReistedEngineContextClassStruct;
begin
  Assert(GetEngineContextClassFromName(cName) = nil, Format('%s already registed!', [cName]));
  new(p);
  p^.Name := cName;
  p^.EngineContextClass := EngineContextClass;
  RegistedEngineContextClassList.Add(p);
  // Classes.RegisterClass(EngineContextClass);
end;

function GetEngineContextClassFromName(cName: SystemString): PReistedEngineContextClassStruct;
var
  i: Integer;
  p: PReistedEngineContextClassStruct;
begin
  Result := nil;
  if RegistedEngineContextClassList.Count > 0 then
    for i := 0 to _RegistedEngineContextClassList.Count - 1 do
      begin
        p := _RegistedEngineContextClassList[i];

        if SameText(p^.Name, cName) then
            Exit(p);
      end;
end;

function GetEngineContextClassRegistedName(EngineContextClass: TClass): SystemString;
var
  i: Integer;
  p: PReistedEngineContextClassStruct;
begin
  Result := '';
  if RegistedEngineContextClassList.Count > 0 then
    for i := 0 to _RegistedEngineContextClassList.Count - 1 do
      begin
        p := _RegistedEngineContextClassList[i];
        if p^.EngineContextClass = EngineContextClass then
            Exit(p^.Name);
      end;
  Assert(False, Format('%s not registed!', [EngineContextClass.ClassName]));
end;

function BuildNodeContextFromCompiledStream(const stream: TCore_Stream): TContextEngineNodeBase;
  function __LoadNodeFromBuild(const AOwnerNode: TContextEngineNodeBase; const df: TDFE): TContextEngineNodeBase;
  var
    clName: SystemString;
    cnt, i: Integer;
    p: PReistedEngineContextClassStruct;
    subdf: TDFE;
  begin
    clName := df.Reader.ReadString;
    cnt := df.Reader.ReadInteger;

    p := GetEngineContextClassFromName(clName);
    Assert(p <> nil, 'bad context compiled format!');

    Result := p^.EngineContextClass.Create(AOwnerNode);
    Assert(Result <> nil, 'bad create context class');

    if AOwnerNode <> nil then
        AOwnerNode.Add(Result);

    Result.LoadFromCompiledDataFrame(df);

    subdf := TDFE.Create;
    for i := 0 to cnt - 1 do
      begin
        df.Reader.ReadDataFrame(subdf);
        subdf.Reader.index := 0;
        __LoadNodeFromBuild(Result, subdf);
        subdf.Clear;
      end;
    DisposeObject(subdf);

    Result.FFirstOpenState.Clear;
    Result.SaveState(Result.FFirstOpenState);

    Result.FLastLoadState.Clear;
    Result.SaveState(Result.FLastLoadState);
  end;

var
  tmpdf: TDFE;
  n: TContextEngineNodeBase;
begin
  tmpdf := TDFE.Create;
  tmpdf.DecodeFrom(stream);
  n := __LoadNodeFromBuild(nil, tmpdf);
  DisposeObject(tmpdf);
  Result := n;
end;

procedure SaveNodeContextState(output: TCore_Stream; RootNode: TContextEngineNodeBase);

  procedure __SaveNode(df: TDFE; n: TContextEngineNodeBase);
  var
    subdf: TDFE;
    i: Integer;
  begin
    df.WriteString(GetEngineContextClassRegistedName(n.ClassType));
    df.WriteInteger(n.Count);
    df.WriteInteger(n.ID);
    n.SaveState(df);

    for i := 0 to n.Count - 1 do
      begin
        subdf := TDFE.Create;
        __SaveNode(subdf, n[i]);
        df.WriteDataFrame(subdf);
        DisposeObject(subdf);
      end;
  end;

var
  df: TDFE;
begin
  df := TDFE.Create;

  __SaveNode(df, RootNode);

  df.EncodeTo(output);
  DisposeObject(df);
end;

procedure LoadNodeContextState(stream: TCore_Stream; RootNode: TContextEngineNodeBase);
  procedure __LoadNode(const AOwnerNode: TContextEngineNodeBase; const df: TDFE);
  var
    clName: SystemString;
    cnt, ID, i: Integer;
    p: PReistedEngineContextClassStruct;
    subdf: TDFE;
  begin
    clName := df.Reader.ReadString;
    cnt := df.Reader.ReadInteger;
    ID := df.Reader.ReadInteger;

    p := GetEngineContextClassFromName(clName);
    Assert(p <> nil, 'bad context compiled format!');

    Assert(AOwnerNode.ClassType = p^.EngineContextClass, 'bad state context class');

    Assert(ID = AOwnerNode.ID, 'bad state id');
    Assert(cnt = AOwnerNode.Count, 'bad children context index');

    AOwnerNode.LoadState(df);

    subdf := TDFE.Create;
    for i := 0 to AOwnerNode.Count - 1 do
      begin
        df.Reader.ReadDataFrame(subdf);
        subdf.Reader.index := 0;
        __LoadNode(AOwnerNode[i], subdf);
        subdf.Clear;
      end;
    DisposeObject(subdf);

    AOwnerNode.FLastLoadState.Clear;
    AOwnerNode.SaveState(AOwnerNode.FLastLoadState);
  end;

var
  tmpdf: TDFE;
begin
  tmpdf := TDFE.Create;
  tmpdf.DecodeFrom(stream);
  __LoadNode(RootNode, tmpdf);
  DisposeObject(tmpdf);
end;

function TContextEngineNodeBase.GetItems(index: Integer): TContextEngineNodeBase;
begin
  Result := FList[index] as TContextEngineNodeBase;
end;

function TContextEngineNodeBase.GetItemsID(AID: Integer): TContextEngineNodeBase;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to Count - 1 do
    if Items[i].FID = AID then
        Exit(Items[i]);
end;

constructor TContextEngineNodeBase.Create(AOwner: TContextEngineNodeBase);
begin
  inherited Create;
  FOwner := AOwner;
  FList := TCore_ListForObj.Create;
  FText := '';
  FClickCounter := 0;
  FUserObjects := nil;
  FUserVariants := nil;

  FInternalInitedStates := [];
  FData := nil;

  FOnDestroy := nil;
  FOnLoaded := nil;
  FOnProgress := nil;

  FPushStateList := TCore_ListForObj.Create;
  FFirstOpenState := TDFE.Create;
  FLastLoadState := TDFE.Create;

  FAcceptProgress := False;
end;

destructor TContextEngineNodeBase.Destroy;
var
  i: Integer;
  OldCtx: TObject;
begin
  if Assigned(FOnDestroy) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnDestroy;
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

  for i := 0 to FPushStateList.Count - 1 do
      DisposeObject(FPushStateList[i]);

  DisposeObject(FPushStateList);
  DisposeObject(FFirstOpenState);
  DisposeObject(FLastLoadState);

  Clear;
  DisposeObject(FList);
  if FUserObjects <> nil then
      DisposeObject(FUserObjects);
  if FUserVariants <> nil then
      DisposeObject(FUserVariants);
  inherited Destroy;
end;

function TContextEngineNodeBase.ROOT: TContextEngineNodeBase;
begin
  Result := Self;
  while Result.Owner <> nil do
      Result := Result.Owner;
end;

function TContextEngineNodeBase.Path: SystemString;
var
  n: TContextEngineNodeBase;
begin
  n := Self;
  Result := Format('%d', [n.ID]);
  while n.Owner <> nil do
    begin
      n := n.Owner;
      Result := Format('%d:%s', [n.ID, Result]);
    end;
end;

function TContextEngineNodeBase.FromPath(ph: SystemString): TContextEngineNodeBase;
var
  r: TContextEngineNodeBase;
  n: SystemString;
  nid: Integer;
begin
  Result := nil;
  if umlTrimSpace(ph).Len = 0 then
      Exit;

  r := ROOT;
  n := ph;

  if StrToInt(umlGetFirstStr(n, ':').Text) = r.ID then
    begin
      n := umlDeleteFirstStr(n, ':').Text;
      while n <> '' do
        begin
          try
            nid := StrToIntDef(umlGetFirstStr(n, ':').Text, 0);
            r := r.ItemsID[nid];
            if r = nil then
                Break;
            n := umlDeleteFirstStr(n, ':').Text;
          except
            r := nil;
            Break;
          end;
        end;
    end
  else
      r := nil;

  Result := r;
end;

function TContextEngineNodeBase.TranslationPath(ph: SystemString): SystemString;
var
  n: TContextEngineNodeBase;
begin
  Result := '';
  n := FromPath(ph);

  if n <> nil then
    begin
      Result := Format('%s', [n.Text]);
      while n.Owner <> nil do
        begin
          n := n.Owner;
          Result := Format('%s \ %s', [n.Text, Result]);
        end;
    end;
end;

function TContextEngineNodeBase.GetRegistedName: SystemString;
begin
  Result := GetEngineContextClassRegistedName(ClassType);
end;

function TContextEngineNodeBase.NewNode(NC: TContextEngineNodeBaseClass): TContextEngineNodeBase;
begin
  Result := NC.Create(Self);
  Add(Result);
end;

procedure TContextEngineNodeBase.Add(n: TContextEngineNodeBase);
begin
  FList.Add(n);
end;

procedure TContextEngineNodeBase.Delete(idx: Integer);
begin
  try
      DisposeObject(TContextEngineNodeBase(FList[idx]));
  except
  end;
end;

function TContextEngineNodeBase.Count: Integer;
begin
  Result := FList.Count;
end;

procedure TContextEngineNodeBase.Clear;
begin
  while Count > 0 do
      DisposeObject(Items[0]);
end;

procedure TContextEngineNodeBase.Progress(deltaTime: Double);
var
  i: Integer;
  OldCtx: TObject;
begin
  if (AcceptProgress) and (Assigned(FOnProgress)) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnProgress(deltaTime);
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;

  for i := 0 to Count - 1 do
    begin
      try
          Items[i].Progress(deltaTime);
      except
      end;
    end;
end;

procedure TContextEngineNodeBase.LoadFromCompiledDataFrame(DataFrame: TDFE);
begin
  FID := DataFrame.Reader.ReadInteger;
  FText := DataFrame.Reader.ReadString;
end;

procedure TContextEngineNodeBase.SaveState(DataFrame: TDFE);
begin
  DataFrame.WriteString(FText);
  DataFrame.WriteCardinal(FClickCounter);
  DataFrame.WriteBool(Assigned(FUserVariants));
  if Assigned(FUserVariants) then
      DataFrame.WriteVariantList(FUserVariants);
end;

procedure TContextEngineNodeBase.LoadState(DataFrame: TDFE);
begin
  FText := DataFrame.Reader.ReadString;
  FClickCounter := DataFrame.Reader.ReadCardinal;
  if DataFrame.Reader.ReadBool then
      DataFrame.Reader.ReadVariantList(UserVariants);
end;

procedure TContextEngineNodeBase.PushState;
var
  DataFrame: TDFE;
begin
  DataFrame := TDFE.Create;
  SaveState(DataFrame);
  DataFrame.Reader.index := 0;
  FPushStateList.Add(DataFrame);
end;

procedure TContextEngineNodeBase.PopState;
var
  DataFrame: TDFE;
begin
  if FPushStateList.Count > 0 then
    begin
      DataFrame := TDFE(FPushStateList[FPushStateList.Count - 1]);
      DataFrame.Reader.index := 0;
      LoadState(DataFrame);
      DisposeObject(DataFrame);
      FPushStateList.Delete(FPushStateList.Count - 1);
    end;
end;

procedure TContextEngineNodeBase.ReductionToFirstOpenState;
begin
  FFirstOpenState.Reader.index := 0;
  LoadState(FFirstOpenState);
end;

procedure TContextEngineNodeBase.ReductionToLastLoadState;
begin
  FLastLoadState.Reader.index := 0;
  LoadState(FLastLoadState);
end;

procedure TContextEngineNodeBase.Install;
begin
  FInternalInitedStates := FInternalInitedStates + [cnisInstalled];
  if Assigned(OnNodeInitedStateChange) then
      OnNodeInitedStateChange(Self);
end;

procedure TContextEngineNodeBase.FullInstall;
  procedure _Install(n: TContextEngineNodeBase);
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

procedure TContextEngineNodeBase.Loaded;
var
  OldCtx: TObject;
begin
  FInternalInitedStates := FInternalInitedStates + [cnisLoaded];

  if Assigned(FOnLoaded) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnLoaded;
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;

  if Assigned(OnNodeInitedStateChange) then
      OnNodeInitedStateChange(Self);
end;

procedure TContextEngineNodeBase.FullLoaded;
  procedure _Loaded(n: TContextEngineNodeBase);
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

function TContextEngineNodeBase.ID: Integer;
begin
  Result := FID;
end;

function TContextEngineNodeBase.Owner: TContextEngineNodeBase;
begin
  Result := FOwner;
end;

function TContextEngineNodeBase.UserObjects: THashObjectList;
begin
  if FUserObjects = nil then
      FUserObjects := THashObjectList.Create(False);
  Result := FUserObjects;
end;

function TContextEngineNodeBase.UserVariants: THashVariantList;
begin
  if FUserVariants = nil then
      FUserVariants := THashVariantList.Create;
  Result := FUserVariants;
end;

procedure TContextEngineNodeBase.ResetAcceptProgressState(v: Boolean);
  procedure __reset(n: TContextEngineNodeBase);
  var
    i: Integer;
  begin
    for i := 0 to n.Count - 1 do
        __reset(n[i]);
    n.FAcceptProgress := v;
  end;

begin
  __reset(ROOT);
end;

constructor TContextEngineNodeRoot.Create(AOwner: TContextEngineNodeBase);
begin
  inherited Create(AOwner);
  FEntryInteractiveNode := '';
end;

destructor TContextEngineNodeRoot.Destroy;
begin
  inherited Destroy;
end;

procedure TContextEngineNodeRoot.LoadFromCompiledDataFrame(DataFrame: TDFE);
begin
  inherited LoadFromCompiledDataFrame(DataFrame);
  FEntryInteractiveNode := DataFrame.Reader.ReadString;
end;

procedure TContextEngineNodeRoot.SetNodeRootTriggerIntf(ADestroy, ALoaded: TNodeEvent; AProgress: TNodeProgressEvent);
begin
  FOnDestroy := ADestroy;
  FOnLoaded := ALoaded;
  FOnProgress := AProgress;
end;

initialization

RegisterEngineContextClass('!Base', TContextEngineNodeBase);
RegisterEngineContextClass('Root', TContextEngineNodeRoot);
RegisterEngineContextClass('Base', TContextEngineNode);

OnNodeInitedStateChange := nil;

finalization

_ClearRegistedEngineContextClassList;

end.
