{ ****************************************************************************** }
{ * Interactive System                                                         * }
{ ****************************************************************************** }
unit Z.ContextEngine.InteractiveNode;

{$DEFINE FPC_DELPHI_MODE}
{$I ..\Z.Define.inc}

interface

uses SysUtils, Z.Core, Z.TextDataEngine,
  Z.ContextEngine.Node,
  Z.DFE, Z.PascalStrings, Z.UPascalStrings;

type
  TContextEngineInteractiveNode = class(TContextEngineNode)
  protected
    FOnInHere, FOnOutHere: TNodeEvent;

    FVisibledTitleText: Boolean;
    FOriginText: TCore_Strings;
    FPrintTriggerInfo: Boolean;

    FOriginTextTable: TCore_ListForObj;
    FActiveOriginTextIndex: Integer;

    procedure SetActiveOriginTextIndex(const Value: Integer);
  public
    constructor Create(AOwner: TContextEngineNodeBase); override;
    destructor Destroy; override;

    procedure SetInteractiveNodeTriggerIntf(AInHere, AOutHere, ADestroy, ALoaded: TNodeEvent; AProgress: TNodeProgressEvent);
    procedure LoadFromCompiledDataFrame(DataFrame: TDFE); override;

    procedure SaveState(DataFrame: TDFE); override;
    procedure LoadState(DataFrame: TDFE); override;

    procedure GetInteractiveSubNodeList(output: TCore_ListForObj);

    // interface operation
    procedure InHere; virtual;
    procedure OutHere; virtual;

    property VisibledTitleText: Boolean read FVisibledTitleText write FVisibledTitleText;
    property OriginText: TCore_Strings read FOriginText;
    property PrintTriggerInfo: Boolean read FPrintTriggerInfo write FPrintTriggerInfo;

    property OriginTextTable: TCore_ListForObj read FOriginTextTable;
    property ActiveOriginTextIndex: Integer read FActiveOriginTextIndex write SetActiveOriginTextIndex;
  end;

  TContextEngineInteractiveSubNode = class(TContextEngineNode)
  protected
    FOnVisible, FOnJump: TNodeEvent;
    FDetail: SystemString;
    FUsesPopupJump: Boolean;
    FJumpInteractiveNode: SystemString;
    FVisible: Boolean;

    FUsedPlanJump: Boolean;
    FPlanJumpTable: TCore_Strings;
    FActivePlanIndex: Integer;

    FNoVisibleTimeCanShowEffect: Boolean;
    // link a task progress from task id
    FLinkTaskProgress: Integer;

    function GetVisible: Boolean; virtual;
  public
    constructor Create(AOwner: TContextEngineNodeBase); override;
    destructor Destroy; override;

    procedure SetInteractiveSubNodeTriggerIntf(AOnVisible, AOnJump, ADestroy, ALoaded: TNodeEvent; AProgress: TNodeProgressEvent);
    procedure LoadFromCompiledDataFrame(DataFrame: TDFE); override;

    procedure SaveState(DataFrame: TDFE); override;
    procedure LoadState(DataFrame: TDFE); override;

    function GetOwnerInteractiveNode: TContextEngineInteractiveNode;

    // interface operation
    function DoJumpInteractiveNode: TContextEngineInteractiveNode;

    property Visible: Boolean read GetVisible write FVisible;

    function GetJumpInteractiveNode: TContextEngineInteractiveNode;

    property detail: SystemString read FDetail write FDetail;
    property UsesPopupJump: Boolean read FUsesPopupJump write FUsesPopupJump;

    property JumpInteractiveNode: SystemString read FJumpInteractiveNode write FJumpInteractiveNode;

    property UsedPlanJump: Boolean read FUsedPlanJump write FUsedPlanJump;
    property PlanJumpTable: TCore_Strings read FPlanJumpTable;
    property ActivePlanIndex: Integer read FActivePlanIndex write FActivePlanIndex;

    property NoVisibleTimeCanShowEffect: Boolean read FNoVisibleTimeCanShowEffect write FNoVisibleTimeCanShowEffect;
    // link a task progress from task id
    property LinkTaskProgress: Integer read FLinkTaskProgress write FLinkTaskProgress;
  end;

  TContextEngineInteractivePopupBackNodeJumpEvent = procedure(popupBackPath: SystemString);

  TContextEngineInteractivePopupBackNode = class(TContextEngineNode)
  protected
    FOnVisible: TNodeEvent;
    FOnJump: TContextEngineInteractivePopupBackNodeJumpEvent;
    FVisible: Boolean;

    function GetVisible: Boolean; virtual;
  public
    constructor Create(AOwner: TContextEngineNodeBase); override;
    destructor Destroy; override;

    procedure SetInteractivePopupBackNodeTriggerIntf(AOnVisible: TNodeEvent; AOnJump: TContextEngineInteractivePopupBackNodeJumpEvent;
      ADestroy, ALoaded: TNodeEvent; AProgress: TNodeProgressEvent);
    procedure LoadFromCompiledDataFrame(DataFrame: TDFE); override;

    procedure SaveState(DataFrame: TDFE); override;
    procedure LoadState(DataFrame: TDFE); override;

    function GetOwnerInteractiveNode: TContextEngineInteractiveNode;
    procedure DoPopupBack(n: TContextEngineInteractiveNode);

    property Visible: Boolean read GetVisible write FVisible;
  end;

  TContextEngineIntroduceNode = class;

  TContextEngineContainerNode = class(TContextEngineNode)
  protected
    FIntroduceSource: TContextEngineIntroduceNode;
  public
    constructor Create(AOwner: TContextEngineNodeBase); override;
    destructor Destroy; override;

    procedure SaveState(DataFrame: TDFE); override;
    procedure LoadState(DataFrame: TDFE); override;

    function GetIntroduceSourceInteractiveNode: TContextEngineInteractiveNode;
    procedure GetInteractiveSubNodeList(output: TCore_ListForObj);

    property IntroduceSource: TContextEngineIntroduceNode read FIntroduceSource write FIntroduceSource;
  end;

  TContextEngineIntroduceNode = class(TContextEngineNode)
  protected
    FIntroduceNodePath: SystemString;
  public
    constructor Create(AOwner: TContextEngineNodeBase); override;
    destructor Destroy; override;

    procedure SaveState(DataFrame: TDFE); override;
    procedure LoadState(DataFrame: TDFE); override;

    procedure LoadFromCompiledDataFrame(DataFrame: TDFE); override;
    function GetOwnerInteractiveNode: TContextEngineInteractiveNode;
    procedure GetInteractiveSubNodeList(output: TCore_ListForObj);

    property IntroduceNodePath: SystemString read FIntroduceNodePath write FIntroduceNodePath;
  end;

implementation

uses Z.Status, Z.ContextEngine.Callback;

procedure TContextEngineInteractiveNode.SetActiveOriginTextIndex(const Value: Integer);
begin
  if (FActiveOriginTextIndex >= 0) and (FActiveOriginTextIndex < FOriginTextTable.Count) then
    begin
      FOriginText.Assign(TCore_Strings(FOriginTextTable[FActiveOriginTextIndex]));
      FActiveOriginTextIndex := Value;
    end;
end;

constructor TContextEngineInteractiveNode.Create(AOwner: TContextEngineNodeBase);
begin
  inherited Create(AOwner);
  FOnInHere := nil;
  FOnOutHere := nil;
  FOriginText := TCore_StringList.Create;

  FOriginTextTable := TCore_ListForObj.Create;
  FActiveOriginTextIndex := -1;
end;

destructor TContextEngineInteractiveNode.Destroy;
var
  i: Integer;
begin
  for i := 0 to FOriginTextTable.Count - 1 do
      DisposeObject(FOriginTextTable[i]);

  DisposeObject(FOriginText);
  DisposeObject(FOriginTextTable);
  inherited Destroy;
end;

procedure TContextEngineInteractiveNode.SetInteractiveNodeTriggerIntf(AInHere, AOutHere, ADestroy, ALoaded: TNodeEvent; AProgress: TNodeProgressEvent);
begin
  FOnInHere := AInHere;
  FOnOutHere := AOutHere;
  FOnDestroy := ADestroy;
  FOnLoaded := ALoaded;
  FOnProgress := AProgress;
end;

procedure TContextEngineInteractiveNode.LoadFromCompiledDataFrame(DataFrame: TDFE);
var
  i, cnt: Integer;
  ns: TCore_Strings;
begin
  inherited LoadFromCompiledDataFrame(DataFrame);
  FVisibledTitleText := DataFrame.Reader.ReadBool;
  DataFrame.Reader.ReadStrings(FOriginText);
  FPrintTriggerInfo := DataFrame.Reader.ReadBool;

  FActiveOriginTextIndex := DataFrame.Reader.ReadInteger;
  cnt := DataFrame.Reader.ReadInteger;
  for i := 0 to FOriginTextTable.Count - 1 do
      DisposeObject(FOriginTextTable[i]);
  FOriginTextTable.Clear;
  for i := 0 to cnt - 1 do
    begin
      ns := TCore_StringList.Create;
      DataFrame.Reader.ReadStrings(ns);
      FOriginTextTable.Add(ns);
    end;
end;

procedure TContextEngineInteractiveNode.SaveState(DataFrame: TDFE);
var
  i: Integer;
begin
  inherited SaveState(DataFrame);
  DataFrame.WriteBool(FVisibledTitleText);
  DataFrame.WriteStrings(FOriginText);
  DataFrame.WriteBool(FPrintTriggerInfo);

  DataFrame.WriteInteger(FActiveOriginTextIndex);
  DataFrame.WriteInteger(FOriginTextTable.Count);
  for i := 0 to FOriginTextTable.Count - 1 do
      DataFrame.WriteStrings(TCore_Strings(FOriginTextTable[i]));
end;

procedure TContextEngineInteractiveNode.LoadState(DataFrame: TDFE);
var
  i, cnt: Integer;
  ns: TCore_Strings;
begin
  inherited LoadState(DataFrame);
  FVisibledTitleText := DataFrame.Reader.ReadBool;
  DataFrame.Reader.ReadStrings(FOriginText);
  FPrintTriggerInfo := DataFrame.Reader.ReadBool;

  FActiveOriginTextIndex := DataFrame.Reader.ReadInteger;
  cnt := DataFrame.Reader.ReadInteger;
  for i := 0 to FOriginTextTable.Count - 1 do
      DisposeObject(FOriginTextTable[i]);
  FOriginTextTable.Clear;
  for i := 0 to cnt - 1 do
    begin
      ns := TCore_StringList.Create;
      DataFrame.Reader.ReadStrings(ns);
      FOriginTextTable.Add(ns);
    end;
end;

procedure TContextEngineInteractiveNode.GetInteractiveSubNodeList(output: TCore_ListForObj);
var
  i: Integer;
  n: TContextEngineNodeBase;
begin
  for i := 0 to Count - 1 do
    begin
      n := Items[i];
      if n is TContextEngineInteractiveSubNode then
          output.Add(n)
      else if n is TContextEngineInteractivePopupBackNode then
          output.Add(n)
      else if n is TContextEngineIntroduceNode then
          TContextEngineIntroduceNode(n).GetInteractiveSubNodeList(output);
    end;
end;

procedure TContextEngineInteractiveNode.InHere;
var
  OldCtx: TObject;
begin
  if Assigned(FOnInHere) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnInHere;
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
end;

procedure TContextEngineInteractiveNode.OutHere;
var
  OldCtx: TObject;
begin
  if Assigned(FOnOutHere) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnOutHere;
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
end;

constructor TContextEngineInteractiveSubNode.Create(AOwner: TContextEngineNodeBase);
begin
  inherited Create(AOwner);
  FOnVisible := nil;
  FOnJump := nil;
  FUsesPopupJump := False;
  FJumpInteractiveNode := '';
  FVisible := True;
  FDetail := '';
  FUsedPlanJump := False;
  FPlanJumpTable := TCore_StringList.Create;
  FActivePlanIndex := -1;
  FNoVisibleTimeCanShowEffect := False;
  // link a task progress from task id
  FLinkTaskProgress := -1;
end;

destructor TContextEngineInteractiveSubNode.Destroy;
begin
  DisposeObject(FPlanJumpTable);
  inherited Destroy;
end;

procedure TContextEngineInteractiveSubNode.SetInteractiveSubNodeTriggerIntf(AOnVisible, AOnJump, ADestroy, ALoaded: TNodeEvent; AProgress: TNodeProgressEvent);
begin
  FOnVisible := AOnVisible;
  FOnJump := AOnJump;
  FOnDestroy := ADestroy;
  FOnLoaded := ALoaded;
  FOnProgress := AProgress;
end;

procedure TContextEngineInteractiveSubNode.LoadFromCompiledDataFrame(DataFrame: TDFE);
begin
  inherited LoadFromCompiledDataFrame(DataFrame);
  FUsesPopupJump := DataFrame.Reader.ReadBool;
  FJumpInteractiveNode := DataFrame.Reader.ReadString;
  FVisible := DataFrame.Reader.ReadBool;
  FDetail := DataFrame.Reader.ReadString;

  FUsedPlanJump := DataFrame.Reader.ReadBool;
  DataFrame.Reader.ReadStrings(FPlanJumpTable);
  FActivePlanIndex := DataFrame.Reader.ReadInteger;

  FNoVisibleTimeCanShowEffect := DataFrame.Reader.ReadBool;
  FLinkTaskProgress := DataFrame.Reader.ReadInteger;
end;

procedure TContextEngineInteractiveSubNode.SaveState(DataFrame: TDFE);
begin
  inherited SaveState(DataFrame);
  DataFrame.WriteBool(FUsesPopupJump);
  DataFrame.WriteString(FJumpInteractiveNode);
  DataFrame.WriteBool(FVisible);
  DataFrame.WriteString(FDetail);

  DataFrame.WriteBool(FUsedPlanJump);
  DataFrame.WriteStrings(FPlanJumpTable);
  DataFrame.WriteInteger(FActivePlanIndex);

  DataFrame.WriteBool(FNoVisibleTimeCanShowEffect);
  DataFrame.WriteInteger(FLinkTaskProgress);
end;

procedure TContextEngineInteractiveSubNode.LoadState(DataFrame: TDFE);
begin
  inherited LoadState(DataFrame);
  FUsesPopupJump := DataFrame.Reader.ReadBool;
  FJumpInteractiveNode := DataFrame.Reader.ReadString;
  FVisible := DataFrame.Reader.ReadBool;
  FDetail := DataFrame.Reader.ReadString;

  FUsedPlanJump := DataFrame.Reader.ReadBool;
  DataFrame.Reader.ReadStrings(FPlanJumpTable);
  FActivePlanIndex := DataFrame.Reader.ReadInteger;

  FNoVisibleTimeCanShowEffect := DataFrame.Reader.ReadBool;
  FLinkTaskProgress := DataFrame.Reader.ReadInteger;
end;

function TContextEngineInteractiveSubNode.GetOwnerInteractiveNode: TContextEngineInteractiveNode;
begin
  if Owner is TContextEngineContainerNode then
      Result := TContextEngineContainerNode(Owner).GetIntroduceSourceInteractiveNode
  else if Owner is TContextEngineInteractiveNode then
      Result := TContextEngineInteractiveNode(Owner)
  else
      Assert(False, 'Illegal struct');
end;

function TContextEngineInteractiveSubNode.GetVisible: Boolean;
var
  OldCtx: TObject;
begin
  if Assigned(FOnVisible) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnVisible;
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
  Result := FVisible;
end;

function TContextEngineInteractiveSubNode.DoJumpInteractiveNode: TContextEngineInteractiveNode;
var
  OldCtx: TObject;
begin
  if Assigned(FOnJump) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnJump;
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
  Result := GetJumpInteractiveNode;
end;

function TContextEngineInteractiveSubNode.GetJumpInteractiveNode: TContextEngineInteractiveNode;
var
  n: TContextEngineNodeBase;
begin
  if FUsedPlanJump then
    begin
      if (FActivePlanIndex >= 0) and (FActivePlanIndex < FPlanJumpTable.Count) then
          n := FromPath(FPlanJumpTable[FActivePlanIndex])
      else
          RaiseInfo('plan jump index error');
    end
  else
      n := FromPath(JumpInteractiveNode);

  if n is TContextEngineInteractiveNode then
      Result := n as TContextEngineInteractiveNode
  else if n is TContextEngineContainerNode then
      Result := TContextEngineContainerNode(n).GetIntroduceSourceInteractiveNode
  else
      Result := nil;
end;

constructor TContextEngineInteractivePopupBackNode.Create(AOwner: TContextEngineNodeBase);
begin
  inherited Create(AOwner);
  FOnVisible := nil;
  FOnJump := nil;
  FVisible := True;
end;

destructor TContextEngineInteractivePopupBackNode.Destroy;
begin
  inherited Destroy;
end;

procedure TContextEngineInteractivePopupBackNode.SetInteractivePopupBackNodeTriggerIntf(AOnVisible: TNodeEvent; AOnJump: TContextEngineInteractivePopupBackNodeJumpEvent;
  ADestroy, ALoaded: TNodeEvent; AProgress: TNodeProgressEvent);
begin
  FOnVisible := AOnVisible;
  FOnJump := AOnJump;
  FOnDestroy := ADestroy;
  FOnLoaded := ALoaded;
  FOnProgress := AProgress;
end;

procedure TContextEngineInteractivePopupBackNode.LoadFromCompiledDataFrame(DataFrame: TDFE);
begin
  inherited LoadFromCompiledDataFrame(DataFrame);
  FVisible := DataFrame.Reader.ReadBool;
end;

procedure TContextEngineInteractivePopupBackNode.SaveState(DataFrame: TDFE);
begin
  inherited SaveState(DataFrame);
  DataFrame.WriteBool(FVisible);
end;

procedure TContextEngineInteractivePopupBackNode.LoadState(DataFrame: TDFE);
begin
  inherited LoadState(DataFrame);
  FVisible := DataFrame.Reader.ReadBool;
end;

function TContextEngineInteractivePopupBackNode.GetOwnerInteractiveNode: TContextEngineInteractiveNode;
begin
  if Owner is TContextEngineContainerNode then
      Result := TContextEngineContainerNode(Owner).GetIntroduceSourceInteractiveNode
  else if Owner is TContextEngineInteractiveNode then
      Result := TContextEngineInteractiveNode(Owner)
  else
      RaiseInfo('Illegal struct');
end;

procedure TContextEngineInteractivePopupBackNode.DoPopupBack(n: TContextEngineInteractiveNode);
var
  OldCtx: TObject;
begin
  if Assigned(FOnJump) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnJump(n.Path);
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
end;

function TContextEngineInteractivePopupBackNode.GetVisible: Boolean;
var
  OldCtx: TObject;
begin
  if Assigned(FOnVisible) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
        try
            FOnVisible;
        except
        end;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
  Result := FVisible;
end;

constructor TContextEngineContainerNode.Create(AOwner: TContextEngineNodeBase);
begin
  inherited Create(AOwner);
  FIntroduceSource := nil;
end;

destructor TContextEngineContainerNode.Destroy;
begin
  inherited Destroy;
end;

procedure TContextEngineContainerNode.SaveState(DataFrame: TDFE);
var
  n: SystemString;
begin
  inherited SaveState(DataFrame);
  if FIntroduceSource <> nil then
      n := FIntroduceSource.Path
  else
      n := '';
  DataFrame.WriteString(n);
end;

procedure TContextEngineContainerNode.LoadState(DataFrame: TDFE);
var
  n: SystemString;
begin
  inherited LoadState(DataFrame);
  n := DataFrame.Reader.ReadString;
  if n <> '' then
      FIntroduceSource := (ROOT.FromPath(n) as TContextEngineIntroduceNode)
  else
      FIntroduceSource := nil;
end;

function TContextEngineContainerNode.GetIntroduceSourceInteractiveNode: TContextEngineInteractiveNode;
begin
  Assert(FIntroduceSource <> nil, 'Illegal Introduce Source');
  Result := FIntroduceSource.GetOwnerInteractiveNode;
end;

procedure TContextEngineContainerNode.GetInteractiveSubNodeList(output: TCore_ListForObj);
var
  i: Integer;
  n: TContextEngineNodeBase;
begin
  for i := 0 to Count - 1 do
    begin
      n := Items[i];
      if n is TContextEngineInteractiveSubNode then
          output.Add(n)
      else if n is TContextEngineInteractivePopupBackNode then
          output.Add(n)
      else if n is TContextEngineIntroduceNode then
          TContextEngineIntroduceNode(n).GetInteractiveSubNodeList(output);
    end;
end;

constructor TContextEngineIntroduceNode.Create(AOwner: TContextEngineNodeBase);
begin
  inherited Create(AOwner);
end;

destructor TContextEngineIntroduceNode.Destroy;
begin
  inherited Destroy;
end;

procedure TContextEngineIntroduceNode.SaveState(DataFrame: TDFE);
begin
  inherited SaveState(DataFrame);
  DataFrame.WriteString(FIntroduceNodePath);
end;

procedure TContextEngineIntroduceNode.LoadState(DataFrame: TDFE);
begin
  inherited LoadState(DataFrame);
  FIntroduceNodePath := DataFrame.Reader.ReadString;
end;

procedure TContextEngineIntroduceNode.LoadFromCompiledDataFrame(DataFrame: TDFE);
begin
  inherited LoadFromCompiledDataFrame(DataFrame);
  FIntroduceNodePath := DataFrame.Reader.ReadString;
end;

function TContextEngineIntroduceNode.GetOwnerInteractiveNode: TContextEngineInteractiveNode;
begin
  if Owner is TContextEngineContainerNode then
      Result := TContextEngineContainerNode(Owner).GetIntroduceSourceInteractiveNode
  else if Owner is TContextEngineInteractiveNode then
      Result := TContextEngineInteractiveNode(Owner)
  else
      RaiseInfo('Illegal struct');
end;

procedure TContextEngineIntroduceNode.GetInteractiveSubNodeList(output: TCore_ListForObj);
var
  n: TContextEngineNodeBase;
  i: Integer;
begin
  n := FromPath(FIntroduceNodePath);
  if n is TContextEngineContainerNode then
    begin
      TContextEngineContainerNode(n).GetInteractiveSubNodeList(output);
      TContextEngineContainerNode(n).IntroduceSource := Self;
    end;
end;

initialization

RegisterEngineContextClass('Interactive', TContextEngineInteractiveNode);
RegisterEngineContextClass('InteractiveSub', TContextEngineInteractiveSubNode);
RegisterEngineContextClass('InteractivePopupBack', TContextEngineInteractivePopupBackNode);

RegisterEngineContextClass('Container', TContextEngineContainerNode);
RegisterEngineContextClass('Introduce', TContextEngineIntroduceNode);

end.
