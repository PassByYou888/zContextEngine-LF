{ ****************************************************************************** }
{ * Interactive System                                                         * }
{ ****************************************************************************** }
unit Z.ContextEngine.NM_LIB;

{$DEFINE FPC_DELPHI_MODE}
{$I ..\Z.Define.inc}

interface

uses SysUtils, Variants, Z.ListEngine, Z.Core, Z.DFE, Z.PascalStrings, Z.UPascalStrings;

type
  TNumberModuleHookInterface = class;
  TNumberModuleEventInterface = class;
  TNumberModuleList = class;
  TNumberModule = class;

  TNumberModuleHook = procedure(Sender: TNumberModuleHookInterface; OldValue: Variant; var NewValue: Variant) of object;

  TNumberModuleHookInterface = class(TCore_Object_Intermediate)
  private
    FOwner: TNumberModule;
    FOwnerList: TCore_ListForObj;
    FOnCurrencyDMHook: TNumberModuleHook;
    FData: Pointer;
  protected
  public
    constructor Create(AOwner: TNumberModule; AOwnerList: TCore_ListForObj);
    destructor Destroy; override;

    property Owner: TNumberModule read FOwner;
    property OnCurrencyDMHook: TNumberModuleHook read FOnCurrencyDMHook write FOnCurrencyDMHook;
    property Data: Pointer read FData write FData;
  end;

  TNumberModuleEvent = procedure(Sender: TNumberModuleEventInterface; NewValue: Variant) of object;

  TNumberModuleEventInterface = class(TCore_Object_Intermediate)
  private
    FOwner: TNumberModule;
    FOwnerList: TCore_ListForObj;
    FOnCurrencyDMEvent: TNumberModuleEvent;
    FData: Pointer;
  protected
  public
    constructor Create(AOwner: TNumberModule; AOwnerList: TCore_ListForObj);
    destructor Destroy; override;

    property Owner: TNumberModule read FOwner;
    property OnCurrencyDMEvent: TNumberModuleEvent read FOnCurrencyDMEvent write FOnCurrencyDMEvent;
    property Data: Pointer read FData write FData;
  end;

  TNumberModuleNotifyEvent = procedure();
  TNumberModuleClickEvent = procedure(var Handled: Boolean);
  TNumberModuleChangeEvent = procedure(OldValue, NewValue: Variant);

  TNumberModule = class(TCore_Object_Intermediate)
  private
    FOwner: TNumberModuleList;
    FName, FSymbolName, FDescription, FDetailDescription: SystemString;
    FData: Pointer;

    FCurrentValueHookList: TCore_ListForObj;
    FCurrentValueChangeAfterEventList: TCore_ListForObj;

    FCurrentValue: Variant;
    FOriginValue: Variant;

    FCustomObjects: THashObjectList;
    FCustomValues: THashVariantList;

    FEnabledHook: Boolean;
    FEnabledEvent: Boolean;

    FOnDestroy, FOnLoaded: TNumberModuleNotifyEvent;
    FOnClick: TNumberModuleClickEvent;
    FOnChange: TNumberModuleChangeEvent;
  private
    procedure SetName(const Value: SystemString);

    function GetCurrentValue: Variant;
    procedure SetCurrentValue(const Value: Variant);

    function GetOriginValue: Variant;
    procedure SetOriginValue(const Value: Variant);

    function GetCustomObjects: THashObjectList;
    function GetCustomValues: THashVariantList;
  private
    procedure DoCurrentValueHook(OldValue: Variant; NewValue: Variant);
    procedure Clear;
  private
    function GetCurrentAsCardinal: Cardinal;
    function GetCurrentAsDouble: Double;
    function GetCurrentAsInt64: Int64;
    function GetCurrentAsInteger: Integer;
    function GetCurrentAsSingle: Single;
    function GetCurrentAsString: SystemString;
    function GetCurrentAsBool: Boolean;

    procedure SetCurrentAsCardinal(const Value: Cardinal);
    procedure SetCurrentAsDouble(const Value: Double);
    procedure SetCurrentAsInt64(const Value: Int64);
    procedure SetCurrentAsInteger(const Value: Integer);
    procedure SetCurrentAsSingle(const Value: Single);
    procedure SetCurrentAsString(const Value: SystemString);
    procedure SetCurrentAsBool(const Value: Boolean);

    function GetOriginAsCardinal: Cardinal;
    function GetOriginAsDouble: Double;
    function GetOriginAsInt64: Int64;
    function GetOriginAsInteger: Integer;
    function GetOriginAsSingle: Single;
    function GetOriginAsString: SystemString;
    function GetOriginAsBool: Boolean;

    procedure SetOriginAsCardinal(const Value: Cardinal);
    procedure SetOriginAsDouble(const Value: Double);
    procedure SetOriginAsInt64(const Value: Int64);
    procedure SetOriginAsInteger(const Value: Integer);
    procedure SetOriginAsSingle(const Value: Single);
    procedure SetOriginAsString(const Value: SystemString);
    procedure SetOriginAsBool(const Value: Boolean);
  public
    constructor Create(AOwner: TNumberModuleList);
    destructor Destroy; override;

    // return handled state
    function DoClick: Boolean;

    // value changed
    procedure UpdateValue;

    // reg hook interface
    function RegisterCurrentValueHook: TNumberModuleHookInterface;
    procedure CopyHookInterfaceFrom(sour: TNumberModule);
    // reg change after event
    function RegisterCurrentValueChangeAfterEvent: TNumberModuleEventInterface;
    procedure CopyChangeAfterEventInterfaceFrom(sour: TNumberModule);
    // copy
    procedure Assign(sour: TNumberModule);
    // use hook change
    property CurrentValue: Variant read GetCurrentValue write SetCurrentValue;
    property OriginValue: Variant read GetOriginValue write SetOriginValue;

    property CurrentAsSingle: Single read GetCurrentAsSingle write SetCurrentAsSingle;
    property CurrentAsDouble: Double read GetCurrentAsDouble write SetCurrentAsDouble;
    property CurrentAsInteger: Integer read GetCurrentAsInteger write SetCurrentAsInteger;
    property CurrentAsInt64: Int64 read GetCurrentAsInt64 write SetCurrentAsInt64;
    property CurrentAsCardinal: Cardinal read GetCurrentAsCardinal write SetCurrentAsCardinal;
    property CurrentAsString: SystemString read GetCurrentAsString write SetCurrentAsString;
    property CurrentAsBool: Boolean read GetCurrentAsBool write SetCurrentAsBool;

    property AsValue: Variant read GetCurrentValue write SetCurrentValue;
    property AsSingle: Single read GetCurrentAsSingle write SetCurrentAsSingle;
    property AsDouble: Double read GetCurrentAsDouble write SetCurrentAsDouble;
    property AsInteger: Integer read GetCurrentAsInteger write SetCurrentAsInteger;
    property AsInt64: Int64 read GetCurrentAsInt64 write SetCurrentAsInt64;
    property AsCardinal: Cardinal read GetCurrentAsCardinal write SetCurrentAsCardinal;
    property AsString: SystemString read GetCurrentAsString write SetCurrentAsString;
    property AsBool: Boolean read GetCurrentAsBool write SetCurrentAsBool;

    property OriginAsSingle: Single read GetOriginAsSingle write SetOriginAsSingle;
    property OriginAsDouble: Double read GetOriginAsDouble write SetOriginAsDouble;
    property OriginAsInteger: Integer read GetOriginAsInteger write SetOriginAsInteger;
    property OriginAsInt64: Int64 read GetOriginAsInt64 write SetOriginAsInt64;
    property OriginAsCardinal: Cardinal read GetOriginAsCardinal write SetOriginAsCardinal;
    property OriginAsString: SystemString read GetOriginAsString write SetOriginAsString;
    property OriginAsBool: Boolean read GetOriginAsBool write SetOriginAsBool;

    // skip hook
    property DirectCurrentValue: Variant read FCurrentValue write FCurrentValue;
    property DirectOriginValue: Variant read FOriginValue write FOriginValue;
    // custom object
    property CustomObjects: THashObjectList read GetCustomObjects;
    // custom value
    property CustomValues: THashVariantList read GetCustomValues;

    property EnabledHook: Boolean read FEnabledHook write FEnabledHook;
    property EnabledEvent: Boolean read FEnabledEvent write FEnabledEvent;

    property Owner: TNumberModuleList read FOwner;
    property Name: SystemString read FName write SetName;
    property SymbolName: SystemString read FSymbolName write FSymbolName;
    property Description: SystemString read FDescription write FDescription;
    property DetailDescription: SystemString read FDetailDescription write FDetailDescription;
    property Data: Pointer read FData write FData;

    procedure SetIntf(AOnDestroy, AOnLoaded: TNumberModuleNotifyEvent;
      AOnClick: TNumberModuleClickEvent; AOnChange: TNumberModuleChangeEvent);
    function ScriptIsActivted: Boolean;
  end;

  TGetDMAsString = function(key: SystemString; DM: TNumberModule): SystemString;

  TNumberModuleList = class(TCore_Object_Intermediate)
  protected
  private
    FList: THashObjectList;
    function GetItems(AName: SystemString): TNumberModule;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Delete(AName: SystemString);
    function Exists(AName: SystemString): Boolean;
    function ExistsIntf(ADM: TNumberModule): Boolean;
    procedure Clear;

    function Macro(const AText, HeadFlag, TailFlag, OwnerFlag: SystemString; out output: SystemString): Boolean;
    function ManualMacro(const AText, HeadFlag, TailFlag, OwnerFlag: SystemString; OnDM2Text: TGetDMAsString; out output: SystemString): Boolean;

    procedure Assign(Source: TNumberModuleList); // create by,zfy, 2011-6-17

    // can merge current
    procedure LoadFromStream(stream: TCore_Stream);
    // save
    procedure SaveToStream(stream: TCore_Stream);

    // laod form text, auto merge current
    procedure LoadFromVariantList(v: THashVariantList);
    // save as text
    procedure SaveToVariantList(v: THashVariantList);

    property Items[AName: SystemString]: TNumberModule read GetItems; default;
    property List: THashObjectList read FList;

    procedure FullInstall;
    procedure FullLoaded;
  end;

  TNumberModuleCalcAutomatedList = class;

  TNumberDataCalcStyle = (dcsInc, dcsDec, dcsIncMul, dcsDecMul);

  TNumberDataCalcData = record
    flag: TCore_Object;
    Data: Variant;
    Style: TNumberDataCalcStyle;
    CancelDelayTime: Double;
    Overlap: Boolean;
    TypeID: SystemString;
    Priority: Cardinal;
    Processed: Boolean;
  end;

  PDMCalcData = ^TNumberDataCalcData;

  TNumberModuleCalcAutomated = class(TCore_Object_Intermediate)
  private
    FOwner: TNumberModuleCalcAutomatedList;
    FDMSource: TNumberModule;
    FCurrentValueHookIntf: TNumberModuleHookInterface;
    FCurrentValueCalcList: TCore_List;
  protected
    procedure DMCurrentValueHookEvent(Sender: TNumberModuleHookInterface; OldValue: Variant; var NewValue: Variant);
  private
    function GetCurrentValueCalcData(flag: TCore_Object): PDMCalcData;
  public
    constructor Create(AOwner: TNumberModuleCalcAutomatedList; ADMSource: TNumberModule);
    destructor Destroy; override;

    procedure Progress(deltaTime: Double);

    procedure ChangeCurrentValueCalcData(flag: TCore_Object; Data: Variant; Style: TNumberDataCalcStyle; CancelDelayTime: Double; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal);
    procedure CancelCurrentValueCalcData(flag: TCore_Object);
    procedure ClearCurrentValueCalcData;

    property Owner: TNumberModuleCalcAutomatedList read FOwner write FOwner;
  end;

  TNumberModuleCalcAutomatedList = class(TCore_Object_Intermediate)
  private
    FList: TCore_ListForObj;

    function GetOrCreate(ADMSource: TNumberModule): TNumberModuleCalcAutomated;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Progress(deltaTime: Double);
    procedure Clear;

    procedure CalcStyleAs_Inc(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal);
    procedure CalcStyleAs_Dec(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal);
    procedure CalcStyleAs_IncMul(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal);
    procedure CalcStyleAs_DecMul(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal);

    procedure DelayCalcStyleAs_Inc(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal; CancelDelayTime: Double);
    procedure DelayCalcStyleAs_Dec(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal; CancelDelayTime: Double);
    procedure DelayCalcStyleAs_IncMul(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal; CancelDelayTime: Double);
    procedure DelayCalcStyleAs_DecMul(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal; CancelDelayTime: Double);

    procedure DeleteFlag(ADMSource: TNumberModule; flag: TCore_Object);
    procedure DeleteAllFlag(flag: TCore_Object);
  end;

implementation

uses Z.UnicodeMixedLib, Z.Status, Z.ContextEngine.Callback;

function __GetDMAsString(key: SystemString; DM: TNumberModule): SystemString;
begin
  if key = '' then
      Result := DM.CurrentAsString
  else if SameText(key, 'Value') then
      Result := DM.CurrentAsString
  else if SameText(key, 'Origin') then
      Result := DM.OriginAsString
  else if SameText(key, 'Name') then
      Result := DM.Name
  else if SameText(key, 'Symbol') then
      Result := DM.SymbolName
  else if SameText(key, 'Description') then
      Result := DM.Description
  else if SameText(key, 'Detail') then
      Result := DM.DetailDescription
  else
      Result := DM.CurrentAsString;
end;

constructor TNumberModuleHookInterface.Create(AOwner: TNumberModule; AOwnerList: TCore_ListForObj);
begin
  inherited Create;
  FOwner := AOwner;
  FOwnerList := AOwnerList;
  FOnCurrencyDMHook := nil;
  if FOwnerList <> nil then
      FOwnerList.Add(Self);
  FData := nil;
end;

destructor TNumberModuleHookInterface.Destroy;
var
  i: Integer;
begin
  i := 0;
  if FOwnerList <> nil then
    while i < FOwnerList.Count do
      begin
        if FOwnerList[i] = Self then
            FOwnerList.Delete(i)
        else
            inc(i);
      end;
  inherited Destroy;
end;

constructor TNumberModuleEventInterface.Create(AOwner: TNumberModule; AOwnerList: TCore_ListForObj);
begin
  inherited Create;
  FOwner := AOwner;
  FOwnerList := AOwnerList;
  FOnCurrencyDMEvent := nil;
  if FOwnerList <> nil then
      FOwnerList.Add(Self);
  FData := nil;
end;

destructor TNumberModuleEventInterface.Destroy;
var
  i: Integer;
begin
  i := 0;
  if FOwnerList <> nil then
    while i < FOwnerList.Count do
      begin
        if FOwnerList[i] = Self then
            FOwnerList.Delete(i)
        else
            inc(i);
      end;
  inherited Destroy;
end;

procedure TNumberModule.SetName(const Value: SystemString);
begin
  if Value <> FName then
    begin
      if FOwner <> nil then
        begin
          if FOwner.FList.ReName(FName, Value) then
              FName := Value;
        end
      else
          FName := Value;
    end;
end;

function TNumberModule.GetCurrentValue: Variant;
begin
  Result := FCurrentValue;
end;

procedure TNumberModule.SetCurrentValue(const Value: Variant);
begin
  DoCurrentValueHook(FCurrentValue, Value);
end;

function TNumberModule.GetOriginValue: Variant;
begin
  Result := FOriginValue;
end;

procedure TNumberModule.SetOriginValue(const Value: Variant);
begin
  FOriginValue := Value;
  DoCurrentValueHook(FCurrentValue, FOriginValue);
end;

function TNumberModule.GetCustomObjects: THashObjectList;
begin
  if FCustomObjects = nil then
      FCustomObjects := THashObjectList.Create(False);
  Result := FCustomObjects;
end;

function TNumberModule.GetCustomValues: THashVariantList;
begin
  if FCustomValues = nil then
      FCustomValues := THashVariantList.Create;
  Result := FCustomValues;
end;

procedure TNumberModule.DoCurrentValueHook(OldValue: Variant; NewValue: Variant);
var
  i: Integer;
  _H: TNumberModuleHookInterface;
  _e: TNumberModuleEventInterface;

  _New: Variant;
  OldCtx: TObject;
begin
  _New := NewValue;
  if (FEnabledHook) then
    for i := 0 to FCurrentValueHookList.Count - 1 do
      begin
        _H := TNumberModuleHookInterface(FCurrentValueHookList[i]);
        if Assigned(_H.FOnCurrencyDMHook) then
          begin
            try
                _H.FOnCurrencyDMHook(_H, FCurrentValue, _New);
            except
            end;
          end;
      end;
  FCurrentValue := _New;
  // trigger change after event
  if (FEnabledEvent) then
    for i := 0 to FCurrentValueChangeAfterEventList.Count - 1 do
      begin
        _e := TNumberModuleEventInterface(FCurrentValueChangeAfterEventList[i]);
        if Assigned(_e.FOnCurrencyDMEvent) then
          begin
            try
                _e.FOnCurrencyDMEvent(_e, FCurrentValue);
            except
            end;
          end;
      end;

  if Assigned(FOnChange) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
          FOnChange(OldValue, NewValue);
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
end;

procedure TNumberModule.Clear;
begin
  while FCurrentValueHookList.Count > 0 do
      DisposeObject(TNumberModuleHookInterface(FCurrentValueHookList[0]));
  while FCurrentValueChangeAfterEventList.Count > 0 do
      DisposeObject(TNumberModuleEventInterface(FCurrentValueChangeAfterEventList[0]));
end;

function TNumberModule.GetCurrentAsCardinal: Cardinal;
begin
  Result := CurrentValue;
end;

function TNumberModule.GetCurrentAsDouble: Double;
begin
  Result := CurrentValue;
end;

function TNumberModule.GetCurrentAsInt64: Int64;
begin
  Result := CurrentValue;
end;

function TNumberModule.GetCurrentAsInteger: Integer;
begin
  Result := CurrentValue;
end;

function TNumberModule.GetCurrentAsSingle: Single;
begin
  Result := CurrentValue;
end;

function TNumberModule.GetCurrentAsString: SystemString;
begin
  Result := VarToStr(CurrentValue);
end;

function TNumberModule.GetCurrentAsBool: Boolean;
begin
  Result := CurrentValue;
end;

procedure TNumberModule.SetCurrentAsCardinal(const Value: Cardinal);
begin
  CurrentValue := Value;
end;

procedure TNumberModule.SetCurrentAsDouble(const Value: Double);
begin
  CurrentValue := Value;
end;

procedure TNumberModule.SetCurrentAsInt64(const Value: Int64);
begin
  CurrentValue := Value;
end;

procedure TNumberModule.SetCurrentAsInteger(const Value: Integer);
begin
  CurrentValue := Value;
end;

procedure TNumberModule.SetCurrentAsSingle(const Value: Single);
begin
  CurrentValue := Value;
end;

procedure TNumberModule.SetCurrentAsString(const Value: SystemString);
begin
  CurrentValue := Value;
end;

procedure TNumberModule.SetCurrentAsBool(const Value: Boolean);
begin
  CurrentValue := Value;
end;

function TNumberModule.GetOriginAsCardinal: Cardinal;
begin
  Result := OriginValue;
end;

function TNumberModule.GetOriginAsDouble: Double;
begin
  Result := OriginValue;
end;

function TNumberModule.GetOriginAsInt64: Int64;
begin
  Result := OriginValue;
end;

function TNumberModule.GetOriginAsInteger: Integer;
begin
  Result := OriginValue;
end;

function TNumberModule.GetOriginAsSingle: Single;
begin
  Result := OriginValue;
end;

function TNumberModule.GetOriginAsString: SystemString;
begin
  Result := VarToStr(OriginValue);
end;

function TNumberModule.GetOriginAsBool: Boolean;
begin
  Result := OriginAsInteger > 0;
end;

procedure TNumberModule.SetOriginAsCardinal(const Value: Cardinal);
begin
  OriginValue := Value;
end;

procedure TNumberModule.SetOriginAsDouble(const Value: Double);
begin
  OriginValue := Value;
end;

procedure TNumberModule.SetOriginAsInt64(const Value: Int64);
begin
  OriginValue := Value;
end;

procedure TNumberModule.SetOriginAsInteger(const Value: Integer);
begin
  OriginValue := Value;
end;

procedure TNumberModule.SetOriginAsSingle(const Value: Single);
begin
  OriginValue := Value;
end;

procedure TNumberModule.SetOriginAsString(const Value: SystemString);
begin
  OriginValue := Value;
end;

procedure TNumberModule.SetOriginAsBool(const Value: Boolean);
begin
  if Value then
      OriginAsInteger := 1
  else
      OriginAsInteger := 0;
end;

constructor TNumberModule.Create(AOwner: TNumberModuleList);
begin
  inherited Create;
  FOwner := AOwner;
  FName := '';
  FSymbolName := '';
  FDescription := '';
  FDetailDescription := '';
  FData := nil;

  FCurrentValueHookList := TCore_ListForObj.Create;

  FCurrentValueChangeAfterEventList := TCore_ListForObj.Create;

  FCustomObjects := nil;
  FCustomValues := nil;

  FCurrentValue := Null;
  FOriginValue := Null;

  FEnabledHook := True;
  FEnabledEvent := True;

  FOnDestroy := nil;
  FOnLoaded := nil;
  FOnClick := nil;
  FOnChange := nil;
end;

destructor TNumberModule.Destroy;
var
  OldCtx: TObject;
begin
  if Assigned(FOnDestroy) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
          FOnDestroy;
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;

  Clear;
  DisposeObject(FCurrentValueChangeAfterEventList);
  DisposeObject(FCurrentValueHookList);

  if FCustomObjects <> nil then
      DisposeObject(FCustomObjects);
  if FCustomValues <> nil then
      DisposeObject(FCustomValues);
  inherited Destroy;
end;

// return handled state
function TNumberModule.DoClick: Boolean;
var
  OldCtx: TObject;
begin
  Result := False;
  if Assigned(FOnClick) then
    begin
      OldCtx := SaveCallbackContext(Self);
      try
          FOnClick(Result);
      finally
        RestoreCallbackContext(OldCtx);
      end;
    end;
end;

procedure TNumberModule.UpdateValue;
begin
  DoCurrentValueHook(FCurrentValue, FOriginValue);
end;

function TNumberModule.RegisterCurrentValueHook: TNumberModuleHookInterface;
begin
  Result := TNumberModuleHookInterface.Create(Self, FCurrentValueHookList);
end;

procedure TNumberModule.CopyHookInterfaceFrom(sour: TNumberModule);
var
  i: Integer;
begin
  // copy new interface
  for i := 0 to sour.FCurrentValueHookList.Count - 1 do
      RegisterCurrentValueHook.OnCurrencyDMHook := TNumberModuleHookInterface(sour.FCurrentValueHookList[i]).OnCurrencyDMHook;
end;

function TNumberModule.RegisterCurrentValueChangeAfterEvent: TNumberModuleEventInterface;
begin
  Result := TNumberModuleEventInterface.Create(Self, FCurrentValueChangeAfterEventList);
end;

procedure TNumberModule.CopyChangeAfterEventInterfaceFrom(sour: TNumberModule);
var
  i: Integer;
begin
  // copy new interface
  for i := 0 to sour.FCurrentValueChangeAfterEventList.Count - 1 do
      RegisterCurrentValueChangeAfterEvent.OnCurrencyDMEvent := TNumberModuleEventInterface(sour.FCurrentValueChangeAfterEventList[i]).OnCurrencyDMEvent;
end;

procedure TNumberModule.Assign(sour: TNumberModule);
begin
  FCurrentValue := sour.FCurrentValue;
  FOriginValue := sour.FOriginValue;
  FName := sour.FName;
  FSymbolName := sour.FSymbolName;
  FDescription := sour.FDescription;
  FDetailDescription := sour.FDetailDescription;
  FData := sour.FData;
end;

procedure TNumberModule.SetIntf(AOnDestroy, AOnLoaded: TNumberModuleNotifyEvent;
  AOnClick: TNumberModuleClickEvent; AOnChange: TNumberModuleChangeEvent);
begin
  FOnDestroy := AOnDestroy;
  FOnLoaded := AOnLoaded;
  FOnClick := AOnClick;
  FOnChange := AOnChange;
end;

function TNumberModule.ScriptIsActivted: Boolean;
begin
  Result := Assigned(FOnLoaded) or Assigned(FOnClick);
end;

function TNumberModuleList.GetItems(AName: SystemString): TNumberModule;
begin
  Result := TNumberModule(FList[AName]);
  if Result = nil then
    begin
      Result := TNumberModule.Create(Self);
      FList[AName] := Result;
      Result.FName := AName;
    end;
end;

constructor TNumberModuleList.Create;
begin
  inherited Create;
  FList := THashObjectList.Create(True);
end;

destructor TNumberModuleList.Destroy;
begin
  DisposeObject(FList);
  inherited Destroy;
end;

procedure TNumberModuleList.Delete(AName: SystemString);
begin
  FList.Delete(AName);
end;

function TNumberModuleList.Exists(AName: SystemString): Boolean;
begin
  Result := FList.Exists(AName);
end;

function TNumberModuleList.ExistsIntf(ADM: TNumberModule): Boolean;
begin
  Result := FList.ExistsObject(ADM);
end;

procedure TNumberModuleList.Clear;
begin
  FList.Clear;
end;

function TNumberModuleList.Macro(const AText, HeadFlag, TailFlag, OwnerFlag: SystemString; out output: SystemString): Boolean;
begin
{$IFDEF FPC}
  Result := ManualMacro(AText, HeadFlag, TailFlag, OwnerFlag, @__GetDMAsString, output);
{$ELSE}
  Result := ManualMacro(AText, HeadFlag, TailFlag, OwnerFlag, __GetDMAsString, output);
{$ENDIF}
end;

function TNumberModuleList.ManualMacro(const AText, HeadFlag, TailFlag, OwnerFlag: SystemString; OnDM2Text: TGetDMAsString; out output: SystemString): Boolean;
{ UTF-8 / byte-transparent macro expansion (fork change: the legacy implementation
  converted through U_String using the RTL system code page, which corrupted UTF-8
  text on non-UTF-8 systems). Flags are ASCII delimiters, so byte scanning is safe
  for both UTF-8 data and untouched legacy GBK data. }
var
  lst: TCore_ListForObj;

  function _GetDM(k: SystemString): TNumberModule;
  var
    i: Integer;
  begin
    for i := 0 to lst.Count - 1 do
      begin
        Result := TNumberModule(lst[i]);
        if (SameText(Result.FSymbolName, k)) or (SameText(Result.FName, k)) then
            Exit;
      end;
    Result := nil;
  end;

  function FindSub(const s, sub: SystemString; startIdx: Integer): Integer;
  var
    j, n, m: Integer;
  begin
    Result := 0;
    m := Length(sub);
    n := Length(s);
    if m = 0 then
        Exit;
    j := startIdx;
    while j <= n - m + 1 do
      begin
        if Copy(s, j, m) = sub then
            Exit(j);
        inc(j);
      end;
  end;

var
  sourStr, KeyText, OwnerKey, SubKey, ExpandText: SystemString;
  hfLen, tfLen, owfLen: Integer;
  bPos, ePos, OwnerPos, nPos: Integer;
  i: Integer;
  DM: TNumberModule;
  procedure AppendPart(const s: SystemString; startPos, count: Integer);
  var
    oldLen: Integer;
  begin
    if count <= 0 then Exit;
    oldLen := Length(output);
    SetLength(output, oldLen + count);
    Move(s[startPos], output[oldLen + 1], count);
  end;
  procedure MarkUTF8Out;
  var
    rb: RawByteString;
  begin
    rb := output;
    SetCodePage(rb, 65001, False);
    output := rb;
  end;
begin
  lst := TCore_ListForObj.Create;
  FList.GetAsList(lst);
  output := '';
  sourStr := AText;
  hfLen := Length(HeadFlag);
  tfLen := Length(TailFlag);
  owfLen := Length(OwnerFlag);
  Result := True;

  if hfLen = 0 then
    begin
      AppendPart(sourStr, 1, Length(sourStr));
      DisposeObject(lst);
  MarkUTF8Out;
      Exit;
    end;

  i := 1;
  while i <= Length(sourStr) do
    begin
      if Copy(sourStr, i, hfLen) = HeadFlag then
        begin
          bPos := i;
          ePos := FindSub(sourStr, TailFlag, i + hfLen);
          if ePos > 0 then
            begin
              KeyText := Copy(sourStr, bPos + hfLen, ePos - (bPos + hfLen));
              OwnerPos := 0;
              if owfLen > 0 then
                  OwnerPos := FindSub(KeyText, OwnerFlag, 1);
              if OwnerPos > 0 then
                begin
                  OwnerKey := Copy(KeyText, 1, OwnerPos - 1);
                  nPos := OwnerPos + owfLen;
                  SubKey := Copy(KeyText, nPos, Length(KeyText) - nPos + 1);

                  DM := _GetDM(OwnerKey);
                  if DM <> nil then
                    begin
                      ExpandText := OnDM2Text(SubKey, DM);
                      AppendPart(ExpandText, 1, Length(ExpandText));
                      i := ePos + tfLen;
                      Continue;
                    end
                  else
                    begin
                      Result := False;
                    end;
                end
              else
                begin
                  DM := _GetDM(KeyText);
                  if DM <> nil then
                    begin
                      ExpandText := OnDM2Text('', DM);
                      AppendPart(ExpandText, 1, Length(ExpandText));
                      i := ePos + tfLen;
                      Continue;
                    end
                  else
                    begin
                      Result := False;
                    end;
                end;
            end;
        end;

      AppendPart(sourStr, i, 1);
      inc(i);
    end;
  DisposeObject(lst);
  MarkUTF8Out;
end;

procedure TNumberModuleList.Assign(Source: TNumberModuleList); // create by,zfy, 2011-6-17
var
  lst: TCore_ListForObj;
  i: Integer;
  newdm, DM: TNumberModule;
begin
  lst := TCore_ListForObj.Create;
  Source.FList.GetAsList(lst);
  for i := 0 to lst.Count - 1 do
    begin
      DM := lst[i] as TNumberModule;
      newdm := Items[DM.Name];
      newdm.Assign(DM);
    end;

  for i := 0 to lst.Count - 1 do
    begin
      DM := lst[i] as TNumberModule;
      DM.UpdateValue;
    end;
  DisposeObject(lst);
end;

procedure TNumberModuleList.LoadFromStream(stream: TCore_Stream);
var
  de: TDFE;
  DM: TNumberModule;
  n: SystemString;
  lst: TCore_ListForObj;
  i: Integer;
begin
  // format
  // name,current value,origin value
  lst := TCore_ListForObj.Create;
  de := TDFE.Create;
  de.DecodeFrom(stream);
  while not de.Reader.IsEnd do
    begin
      n := de.Reader.ReadString;
      DM := GetItems(n);
      DM.SymbolName := de.Reader.ReadString;
      DM.Description := de.Reader.ReadString;
      DM.DetailDescription := de.Reader.ReadString;
      DM.DirectOriginValue := de.Reader.ReadVariant;
      DM.DirectOriginValue := de.Reader.ReadVariant;
      lst.Add(DM);
    end;
  DisposeObject(de);
  for i := 0 to lst.Count - 1 do
    begin
      DM := TNumberModule(lst[i]);
      DM.UpdateValue;
    end;
  DisposeObject(lst);
end;

procedure TNumberModuleList.SaveToStream(stream: TCore_Stream);
var
  de: TDFE;
  lst: TCore_ListForObj;
  i: Integer;
  DM: TNumberModule;
begin
  // format
  // name,current value,origin value
  lst := TCore_ListForObj.Create;
  FList.GetAsList(lst);
  de := TDFE.Create;
  for i := 0 to lst.Count - 1 do
    begin
      DM := TNumberModule(lst[i]);
      de.WriteString(DM.Name);
      de.WriteString(DM.SymbolName);
      de.WriteString(DM.Description);
      de.WriteString(DM.DetailDescription);
      de.WriteVariant(DM.OriginValue);
      de.WriteVariant(DM.CurrentValue);
    end;
  de.EncodeTo(stream);
  DisposeObject(de);
  DisposeObject(lst);
end;

procedure TNumberModuleList.LoadFromVariantList(v: THashVariantList);
var
  NL: TCore_StringList;
  i: Integer;
  lst: TCore_ListForObj;
  DM: TNumberModule;
begin
  lst := TCore_ListForObj.Create;

  NL := TCore_StringList.Create;
  v.GetNameList(NL);

  for i := 0 to NL.Count - 1 do
    begin
      DM := GetItems(NL[i]);
      DM.DirectOriginValue := v[DM.Name];
      DM.DirectCurrentValue := DM.DirectOriginValue;
      lst.Add(DM);
    end;
  DisposeObject(NL);

  for i := 0 to lst.Count - 1 do
    begin
      DM := TNumberModule(lst[i]);
      DM.UpdateValue;
    end;
  DisposeObject(lst);
end;

procedure TNumberModuleList.SaveToVariantList(v: THashVariantList);
var
  lst: TCore_StringList;
  i: Integer;
  DM: TNumberModule;
begin
  lst := TCore_StringList.Create;
  FList.GetListData(lst);
  for i := 0 to lst.Count - 1 do
    begin
      DM := TNumberModule(lst.Objects[i]);
      v[DM.Name] := DM.OriginValue;
    end;
  DisposeObject(lst);
end;

procedure TNumberModuleList.FullInstall;
begin
end;

procedure TNumberModuleList.FullLoaded;
var
  lst: TCore_ListForObj;
  i: Integer;
  DM: TNumberModule;
  OldCtx: TObject;
begin
  lst := TCore_ListForObj.Create;
  FList.GetAsList(lst);
  for i := 0 to lst.Count - 1 do
    begin
      DM := TNumberModule(lst[i]);
      if Assigned(DM.FOnLoaded) then
        begin
          OldCtx := SaveCallbackContext(DM);
          try
              DM.FOnLoaded;
          finally
            RestoreCallbackContext(OldCtx);
          end;
        end;
    end;
  DisposeObject(lst);
end;

procedure TNumberModuleCalcAutomated.DMCurrentValueHookEvent(Sender: TNumberModuleHookInterface; OldValue: Variant; var NewValue: Variant);
  function CheckFlagObj(ignore: PDMCalcData): Boolean;
  var
    i: Integer;
    p: PDMCalcData;
  begin
    Result := True;

    for i := 0 to FCurrentValueCalcList.Count - 1 do
      begin
        p := FCurrentValueCalcList[i];
        if (p <> ignore) and (p^.Processed) then
          begin
            if (p^.TypeID = ignore^.TypeID) and (p^.Priority >= ignore^.Priority) then
              begin
                Result := False;
                Exit;
              end;
          end;
      end;
  end;

  procedure ProcessCalcStyle(p: PDMCalcData);
  begin
    case p^.Style of
      dcsInc:
        NewValue := NewValue + p^.Data;

      dcsDec:
        NewValue := NewValue - p^.Data;

      dcsIncMul:
        NewValue := NewValue + FDMSource.OriginValue * p^.Data;

      dcsDecMul:
        NewValue := NewValue - FDMSource.OriginValue * p^.Data;
      else
        Assert(False);
    end;
    p^.Processed := True;
  end;

var
  i: Integer;
  p: PDMCalcData;
  b: Boolean;
begin
  for i := 0 to FCurrentValueCalcList.Count - 1 do
      PDMCalcData(FCurrentValueCalcList[i])^.Processed := False;

  for i := 0 to FCurrentValueCalcList.Count - 1 do
    begin
      p := FCurrentValueCalcList[i];
      b := p^.Overlap;
      if not b then
          b := CheckFlagObj(p);
      if b then
        begin
          ProcessCalcStyle(p);
        end;
    end;
end;

function TNumberModuleCalcAutomated.GetCurrentValueCalcData(flag: TCore_Object): PDMCalcData;
var
  i: Integer;
begin
  for i := 0 to FCurrentValueCalcList.Count - 1 do
    if PDMCalcData(FCurrentValueCalcList[i])^.flag = flag then
      begin
        Result := FCurrentValueCalcList[i];
        Exit;
      end;
  Result := nil;
end;

constructor TNumberModuleCalcAutomated.Create(AOwner: TNumberModuleCalcAutomatedList; ADMSource: TNumberModule);
begin
  inherited Create;
  FOwner := AOwner;
  FDMSource := ADMSource;

  FCurrentValueHookIntf := FDMSource.RegisterCurrentValueHook;
  FCurrentValueHookIntf.OnCurrencyDMHook := DMCurrentValueHookEvent;
  FCurrentValueCalcList := TCore_List.Create;
end;

destructor TNumberModuleCalcAutomated.Destroy;
begin
  ClearCurrentValueCalcData;
  DisposeObject(FCurrentValueCalcList);
  DisposeObject(FCurrentValueHookIntf);
  inherited Destroy;
end;

procedure TNumberModuleCalcAutomated.Progress(deltaTime: Double);
var
  i: Integer;
  p: PDMCalcData;
begin
  i := 0;
  while i < FCurrentValueCalcList.Count do
    begin
      p := FCurrentValueCalcList[i];
      if p^.CancelDelayTime > 0 then
        begin
          if p^.CancelDelayTime - deltaTime <= 0 then
            begin
              Dispose(p);
              FCurrentValueCalcList.Delete(i);
            end
          else
            begin
              p^.CancelDelayTime := p^.CancelDelayTime - deltaTime;
              inc(i);
            end;
        end
      else
          inc(i);
    end;
end;

procedure TNumberModuleCalcAutomated.ChangeCurrentValueCalcData(flag: TCore_Object; Data: Variant; Style: TNumberDataCalcStyle; CancelDelayTime: Double; Overlap: Boolean; TypeID: SystemString;
  Priority: Cardinal);
var
  p: PDMCalcData;
begin
  p := GetCurrentValueCalcData(flag);
  if p = nil then
    begin
      new(p);
      FCurrentValueCalcList.Add(p);
    end;
  p^.flag := flag;
  p^.Data := Data;
  p^.Style := Style;
  p^.CancelDelayTime := CancelDelayTime;
  p^.Overlap := Overlap;
  p^.TypeID := LowerCase(TypeID);
  p^.Priority := Priority;
  p^.Processed := False;
  FDMSource.UpdateValue;
end;

procedure TNumberModuleCalcAutomated.CancelCurrentValueCalcData(flag: TCore_Object);
var
  i: Integer;
  p: PDMCalcData;
  ANeedUpdate: Boolean;
begin
  i := 0;
  ANeedUpdate := False;
  while i < FCurrentValueCalcList.Count do
    begin
      p := FCurrentValueCalcList[i];
      if p^.flag = flag then
        begin
          Dispose(p);
          FCurrentValueCalcList.Delete(i);
          ANeedUpdate := True;
        end
      else
          inc(i);
    end;
  if ANeedUpdate then
      FDMSource.UpdateValue;
end;

procedure TNumberModuleCalcAutomated.ClearCurrentValueCalcData;
var
  i: Integer;
begin
  for i := 0 to FCurrentValueCalcList.Count - 1 do
      Dispose(PDMCalcData(FCurrentValueCalcList[i]));
  FCurrentValueCalcList.Clear;
end;

function TNumberModuleCalcAutomatedList.GetOrCreate(ADMSource: TNumberModule): TNumberModuleCalcAutomated;
var
  i: Integer;
begin
  for i := 0 to FList.Count - 1 do
    begin
      Result := TNumberModuleCalcAutomated(FList[i]);
      if Result.FDMSource = ADMSource then
          Exit;
    end;
  Result := TNumberModuleCalcAutomated.Create(Self, ADMSource);
  FList.Add(Result);
end;

constructor TNumberModuleCalcAutomatedList.Create;
begin
  inherited Create;
  FList := TCore_ListForObj.Create;
end;

destructor TNumberModuleCalcAutomatedList.Destroy;
begin
  Clear;
  DisposeObject(FList);
  inherited Destroy;
end;

procedure TNumberModuleCalcAutomatedList.Progress(deltaTime: Double);
var
  i: Integer;
begin
  for i := 0 to FList.Count - 1 do
      TNumberModuleCalcAutomated(FList[i]).Progress(deltaTime);
end;

procedure TNumberModuleCalcAutomatedList.Clear;
var
  i: Integer;
begin
  for i := 0 to FList.Count - 1 do
      DisposeObject(TNumberModuleCalcAutomated(FList[i]));
  FList.Clear;
end;

procedure TNumberModuleCalcAutomatedList.CalcStyleAs_Inc(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal);
begin
  GetOrCreate(ADMSource).ChangeCurrentValueCalcData(flag, Data, dcsInc, 0, Overlap, TypeID, Priority);
end;

procedure TNumberModuleCalcAutomatedList.CalcStyleAs_Dec(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal);
begin
  GetOrCreate(ADMSource).ChangeCurrentValueCalcData(flag, Data, dcsDec, 0, Overlap, TypeID, Priority);
end;

procedure TNumberModuleCalcAutomatedList.CalcStyleAs_IncMul(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal);
begin
  GetOrCreate(ADMSource).ChangeCurrentValueCalcData(flag, Data, dcsIncMul, 0, Overlap, TypeID, Priority);
end;

procedure TNumberModuleCalcAutomatedList.CalcStyleAs_DecMul(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal);
begin
  GetOrCreate(ADMSource).ChangeCurrentValueCalcData(flag, Data, dcsDecMul, 0, Overlap, TypeID, Priority);
end;

procedure TNumberModuleCalcAutomatedList.DelayCalcStyleAs_Inc(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal;
  CancelDelayTime: Double);
begin
  GetOrCreate(ADMSource).ChangeCurrentValueCalcData(flag, Data, dcsInc, CancelDelayTime, Overlap, TypeID, Priority);
end;

procedure TNumberModuleCalcAutomatedList.DelayCalcStyleAs_Dec(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal;
  CancelDelayTime: Double);
begin
  GetOrCreate(ADMSource).ChangeCurrentValueCalcData(flag, Data, dcsDec, CancelDelayTime, Overlap, TypeID, Priority);
end;

procedure TNumberModuleCalcAutomatedList.DelayCalcStyleAs_IncMul(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal;
  CancelDelayTime: Double);
begin
  GetOrCreate(ADMSource).ChangeCurrentValueCalcData(flag, Data, dcsIncMul, CancelDelayTime, Overlap, TypeID, Priority);
end;

procedure TNumberModuleCalcAutomatedList.DelayCalcStyleAs_DecMul(ADMSource: TNumberModule; flag: TCore_Persistent_Intermediate; Data: Variant; Overlap: Boolean; TypeID: SystemString; Priority: Cardinal;
  CancelDelayTime: Double);
begin
  GetOrCreate(ADMSource).ChangeCurrentValueCalcData(flag, Data, dcsDecMul, CancelDelayTime, Overlap, TypeID, Priority);
end;

procedure TNumberModuleCalcAutomatedList.DeleteFlag(ADMSource: TNumberModule; flag: TCore_Object);
begin
  GetOrCreate(ADMSource).CancelCurrentValueCalcData(flag);
end;

procedure TNumberModuleCalcAutomatedList.DeleteAllFlag(flag: TCore_Object);
var
  i: Integer;
begin
  for i := 0 to FList.Count - 1 do
      TNumberModuleCalcAutomated(FList[i]).CancelCurrentValueCalcData(flag);
end;

procedure test;
var
  NL: TNumberModuleList;
  n: SystemString;
begin
  NL := TNumberModuleList.Create;
  NL['a'].OriginValue := '123';
  NL['a'].Description := 'hahahaha';
  NL.Macro('hello <a.Description> world', '<', '>', '.', n);
  NL.Free;

end;

initialization

finalization

end.
