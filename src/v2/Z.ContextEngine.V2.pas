unit Z.ContextEngine.V2;

{ zContextEngine v2 data model (JSON project format), package packer and
  script/resource helpers.

  FPC/Lazarus (fpjson). The runtime core units in src/core stay dual-compiler;
  this v2 tooling layer is FPC-first.

  v2 project directory layout:
    project.json      - nodes / tasks / numbers / scripts / meta (UTF-8 JSON)
    resources/*       - raw resource files referenced by the package
}

{$mode delphi}{$H+}

interface

uses
  SysUtils, Classes, Variants,
  fpjson, jsonparser,
  Z.Core, Z.DFE, Z.MemoryStream, Z.ListEngine, Z.PascalStrings, Z.UPascalStrings,
  Z.ZDB, Z.ZDB.ItemStream_LIB;

const
  V2_SCHEMA_NAME = 'zcontext-v2';
  V2_SCHEMA_VERSION = 2;

{ Converts between SystemString (raw package bytes) and UTF-8 strings without
  implicit RTL code-page conversions. }
function SysStr(const u: UTF8String): SystemString;
function U8Str(const s: SystemString): UTF8String;

type
  TV2Script = class
  public
    Active: Boolean;
    Style: UTF8String;
    UsedSymbolName: Boolean;
    SymbolName: UTF8String;
    Code: TStringList;
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function Clone: TV2Script;
  end;

  TV2ScriptUnit = class
  public
    Name: UTF8String;
    Source: TStringList;
    constructor Create;
    destructor Destroy; override;
  end;

  TV2Node = class
  public
    ID: Integer;
    Cls: UTF8String;
    Text: UTF8String;
    Expanded: Boolean;
    { Root }
    Entry: UTF8String;
    { Interactive }
    VisibledTitle: Boolean;
    OriginText: TStringList;
    PrintTriggerInfo: Boolean;
    ActiveOriginTextIndex: Integer;
    OriginTextTable: TList; // of TStringList
    { InteractiveSub / InteractivePopupBack }
    UsesPopupJump: Boolean;
    Jump: UTF8String;
    Visible: Boolean;
    Detail: UTF8String;
    UsedPlanJump: Boolean;
    PlanJumpTable: TStringList;
    ActivePlanIndex: Integer;
    NoVisibleTimeCanShowEffect: Boolean;
    LinkTaskProgress: Integer;
    { Introduce }
    IntroduceNode: UTF8String;
    Script: TV2Script;
    Children: TList; // of TV2Node
    constructor Create(const ACls: UTF8String; AID: Integer);
    destructor Destroy; override;
    function AddChild(const ACls: UTF8String; AID: Integer): TV2Node;
    function IsInteractiveText: Boolean;
    procedure ClearOriginTextTable;
  end;

  TV2Task = class
  public
    Cls: UTF8String;
    ID: Integer;
    Visible: Boolean;
    Extracted: Boolean;
    Silence: Boolean;
    Name: UTF8String;
    Flag: UTF8String;
    Text: UTF8String;
    Description: TStringList;
    StateInformation: UTF8String;
    StateOpened: Boolean;
    StateFinished: Boolean;
    Log: TStringList;
    UserVariants: THashVariantList;
    Script: TV2Script;
    { ClockTimeBase }
    EnabledTimer: Boolean;
    TriggerCycle: Double;
    UsedTime: Double;
    Children: TList; // of TV2Task
    constructor Create(const ACls: UTF8String; AID: Integer);
    destructor Destroy; override;
    function AddChild(const ACls: UTF8String; AID: Integer): TV2Task;
  end;

  TV2Number = class
  public
    Name: UTF8String;
    SymbolName: UTF8String;
    Description: UTF8String;
    DetailDescription: UTF8String;
    Origin: Variant;
    Current: Variant;
    Script: TV2Script;
    constructor Create;
    destructor Destroy; override;
  end;

  TV2Project = class
  public
    Title: UTF8String;
    StateFilePrefix: UTF8String;
    Author: UTF8String;
    Web: UTF8String;
    Welcome: TStringList;
    LicenseActivated: Boolean;
    LicenseTitle: UTF8String;
    LicenseText: TStringList;
    Root: TV2Node;
    TaskRoot: TV2Task;
    Numbers: TList; // of TV2Number
    ResourceNames: TStringList; // sorted file names inside resources/
    ScriptUnits: TList; // of TV2ScriptUnit - legacy project script library units (*.pas)
    constructor Create;
    destructor Destroy; override;
    function AddNumber: TV2Number;
    procedure ClearNumbers;
    procedure SaveJsonFile(const FileName: UTF8String);
    procedure SaveJsonTo(out s: UTF8String);
    procedure LoadJsonFrom(const s: UTF8String);
    procedure LoadJsonFile(const FileName: UTF8String);
    { Builds the legacy-compatible zlib DFE package consumed by
      TContextInterfaceDataEngine.Create(GamePackage: TCore_Stream). }
    procedure Pack(const ResourcesDir: UTF8String; Output: TCore_Stream);
  end;

  { JSON helpers shared by v2 tools }
  function JsonGet(O: TJSONObject; const Key: UTF8String): TJSONData;
  function JsonStr(O: TJSONObject; const Key: UTF8String; const Def: UTF8String = ''): UTF8String;
  function JsonBool(O: TJSONObject; const Key: UTF8String; Def: Boolean = False): Boolean;
  function JsonInt(O: TJSONObject; const Key: UTF8String; Def: Int64 = 0): Int64;
  function JsonDbl(O: TJSONObject; const Key: UTF8String; Def: Double = 0): Double;
  function JsonObj(O: TJSONObject; const Key: UTF8String): TJSONObject;
  function JsonArr(O: TJSONObject; const Key: UTF8String): TJSONArray;
  function JsonToVariant(j: TJSONData): Variant;
  function VariantToJson(const v: Variant): TJSONData;
  procedure JsonArrToStrings(A: TJSONArray; L: TStringList);
  function StringsToJsonArray(L: TStrings): TJSONArray;

implementation

{ ============================ byte-safe strings ============================ }

function SysStr(const u: UTF8String): SystemString;
begin
  SetLength(Result, Length(u));
  if Length(u) > 0 then
    Move(u[1], Result[1], Length(u));
end;

function U8Str(const s: SystemString): UTF8String;
begin
  SetLength(Result, Length(s));
  if Length(s) > 0 then
    Move(s[1], Result[1], Length(s));
end;

function U8(const s: string): UTF8String;
begin
  Result := UTF8String(s);
end;

{ ============================== JSON helpers =============================== }

function JsonGet(O: TJSONObject; const Key: UTF8String): TJSONData;
begin
  if O = nil then
    Exit(nil);
  Result := O.Find(Key);
end;

function JsonStr(O: TJSONObject; const Key: UTF8String; const Def: UTF8String): UTF8String;
var
  d: TJSONData;
begin
  d := JsonGet(O, Key);
  if (d <> nil) and (d.JSONType = jtString) then
    Result := d.AsString
  else
    Result := Def;
end;

function JsonBool(O: TJSONObject; const Key: UTF8String; Def: Boolean): Boolean;
var
  d: TJSONData;
begin
  d := JsonGet(O, Key);
  if (d <> nil) and (d.JSONType = jtBoolean) then
    Result := d.AsBoolean
  else
    Result := Def;
end;

function JsonInt(O: TJSONObject; const Key: UTF8String; Def: Int64): Int64;
var
  d: TJSONData;
begin
  d := JsonGet(O, Key);
  if (d <> nil) and (d.JSONType = jtNumber) then
    Result := d.AsInt64
  else
    Result := Def;
end;

function JsonDbl(O: TJSONObject; const Key: UTF8String; Def: Double): Double;
var
  d: TJSONData;
begin
  d := JsonGet(O, Key);
  if (d <> nil) and (d.JSONType = jtNumber) then
    Result := d.AsFloat
  else
    Result := Def;
end;

function JsonObj(O: TJSONObject; const Key: UTF8String): TJSONObject;
var
  d: TJSONData;
begin
  d := JsonGet(O, Key);
  if (d <> nil) and (d.JSONType = jtObject) then
    Result := TJSONObject(d)
  else
    Result := nil;
end;

function JsonArr(O: TJSONObject; const Key: UTF8String): TJSONArray;
var
  d: TJSONData;
begin
  d := JsonGet(O, Key);
  if (d <> nil) and (d.JSONType = jtArray) then
    Result := TJSONArray(d)
  else
    Result := nil;
end;

function JsonToVariant(j: TJSONData): Variant;
var
  v: Variant;
  i64: Int64;
begin
  if j = nil then
    Exit(Null);
  case j.JSONType of
    jtNull: Result := Null;
    jtBoolean: Result := Boolean(j.AsBoolean);
    jtNumber:
      begin
        i64 := j.AsInt64;
        if (j is TJSONFloatNumber) or (i64 < Low(Integer)) or (i64 > High(Integer)) then
          Result := Double(j.AsFloat)
        else
          Result := Integer(i64);
      end;
    jtString: Result := Variant(UTF8String(j.AsString));
  else
    begin
      v := j.AsJSON;
      Result := v;
    end;
  end;
end;

function VariantToJson(const v: Variant): TJSONData;
var
  s: UTF8String;
begin
  case VarType(v) and varTypeMask of
    varEmpty, varNull: Result := TJSONNull.Create;
    varBoolean: Result := TJSONBoolean.Create(Boolean(v));
    varInteger, varSmallint, varShortInt, varByte, varWord, varLongWord:
      Result := TJSONIntegerNumber.Create(Integer(v));
    varInt64: Result := TJSONInt64Number.Create(Int64(v));
    varSingle, varDouble, varCurrency:
      Result := TJSONFloatNumber.Create(Double(v));
    varString, varOleStr:
      begin
        s := UTF8String(VarToStr(v));
        Result := TJSONString.Create(s);
      end;
  else
    begin
      s := UTF8String(VarToStr(v));
      Result := TJSONString.Create(s);
    end;
  end;
end;

procedure JsonArrToStrings(A: TJSONArray; L: TStringList);
var
  i: Integer;
  d: TJSONData;
begin
  if A = nil then
    Exit;
  for i := 0 to A.Count - 1 do
  begin
    d := A.Items[i];
    if d.JSONType = jtString then
      L.Add(UTF8String(d.AsString))
    else if d.JSONType = jtNull then
      L.Add('')
    else
      L.Add(UTF8String(d.AsJSON));
  end;
end;

function StringsToJsonArray(L: TStrings): TJSONArray;
var
  i: Integer;
begin
  Result := TJSONArray.Create;
  if L = nil then
    Exit;
  for i := 0 to L.Count - 1 do
    Result.Add(UTF8String(L[i]));
end;

{ =============================== TV2Script ================================= }

constructor TV2Script.Create;
begin
  inherited Create;
  Active := False;
  Style := 'pascal';
  UsedSymbolName := False;
  SymbolName := '';
  Code := TStringList.Create;
end;

destructor TV2Script.Destroy;
begin
  Code.Free;
  inherited Destroy;
end;

procedure TV2Script.Clear;
begin
  Active := False;
  Style := 'pascal';
  UsedSymbolName := False;
  SymbolName := '';
  Code.Clear;
end;

function TV2Script.Clone: TV2Script;
begin
  Result := TV2Script.Create;
  Result.Active := Active;
  Result.Style := Style;
  Result.UsedSymbolName := UsedSymbolName;
  Result.SymbolName := SymbolName;
  Result.Code.Assign(Code);
end;

procedure ScriptToJson(S: TV2Script; O: TJSONObject);
begin
  O.Add('active', S.Active);
  O.Add('style', TJSONString.Create(S.Style));
  O.Add('code', StringsToJsonArray(S.Code));
  if S.UsedSymbolName then
    O.Add('usedSymbolName', True);
  if S.SymbolName <> '' then
    O.Add('symbolName', TJSONString.Create(S.SymbolName));
end;

procedure ScriptFromJson(S: TV2Script; O: TJSONObject);
begin
  S.Clear;
  if O = nil then
    Exit;
  S.Active := JsonBool(O, 'active', False);
  S.Style := JsonStr(O, 'style', 'pascal');
  S.UsedSymbolName := JsonBool(O, 'usedSymbolName', False);
  S.SymbolName := JsonStr(O, 'symbolName', '');
  JsonArrToStrings(JsonArr(O, 'code'), S.Code);
end;

{ ================================= TV2Node ================================= }

constructor TV2Node.Create(const ACls: UTF8String; AID: Integer);
begin
  inherited Create;
  Cls := ACls;
  ID := AID;
  Text := '';
  Expanded := True;
  Entry := '';
  VisibledTitle := False;
  OriginText := TStringList.Create;
  PrintTriggerInfo := False;
  ActiveOriginTextIndex := -1;
  OriginTextTable := TList.Create;
  UsesPopupJump := False;
  Jump := '';
  Visible := True;
  Detail := '';
  UsedPlanJump := False;
  PlanJumpTable := TStringList.Create;
  ActivePlanIndex := -1;
  NoVisibleTimeCanShowEffect := False;
  LinkTaskProgress := -1;
  IntroduceNode := '';
  Script := TV2Script.Create;
  Children := TList.Create;
end;

destructor TV2Node.Destroy;
begin
  ClearOriginTextTable;
  OriginTextTable.Free;
  OriginText.Free;
  PlanJumpTable.Free;
  Script.Free;
  Children.Free;
  inherited Destroy;
end;

function TV2Node.AddChild(const ACls: UTF8String; AID: Integer): TV2Node;
begin
  Result := TV2Node.Create(ACls, AID);
  Children.Add(Result);
end;

function TV2Node.IsInteractiveText: Boolean;
begin
  Result := SameText(Cls, 'Interactive');
end;

procedure TV2Node.ClearOriginTextTable;
var
  i: Integer;
begin
  for i := 0 to OriginTextTable.Count - 1 do
    TStringList(OriginTextTable[i]).Free;
  OriginTextTable.Clear;
end;

procedure NodeToJson(N: TV2Node; O: TJSONObject);
var
  arr: TJSONArray;
  sub: TStringList;
  i: Integer;
  co: TJSONObject;
begin
  O.Add('id', N.ID);
  O.Add('class', TJSONString.Create(N.Cls));
  O.Add('text', TJSONString.Create(N.Text));
  if not N.Expanded then
    O.Add('expanded', False);

  if SameText(N.Cls, 'Root') then
    O.Add('entry', TJSONString.Create(N.Entry))
  else if SameText(N.Cls, 'Interactive') then
  begin
    O.Add('visibledTitle', N.VisibledTitle);
    O.Add('originText', StringsToJsonArray(N.OriginText));
    O.Add('printTriggerInfo', N.PrintTriggerInfo);
    O.Add('activeOriginTextIndex', N.ActiveOriginTextIndex);
    arr := TJSONArray.Create;
    for i := 0 to N.OriginTextTable.Count - 1 do
      arr.Add(StringsToJsonArray(TStrings(N.OriginTextTable[i])));
    O.Add('originTextTable', arr);
  end
  else if SameText(N.Cls, 'InteractiveSub') then
  begin
    O.Add('usesPopupJump', N.UsesPopupJump);
    O.Add('jump', TJSONString.Create(N.Jump));
    O.Add('visible', N.Visible);
    O.Add('detail', TJSONString.Create(N.Detail));
    O.Add('usedPlanJump', N.UsedPlanJump);
    O.Add('planJumpTable', StringsToJsonArray(N.PlanJumpTable));
    O.Add('activePlanIndex', N.ActivePlanIndex);
    O.Add('noVisibleTimeCanShowEffect', N.NoVisibleTimeCanShowEffect);
    O.Add('linkTaskProgress', N.LinkTaskProgress);
  end
  else if SameText(N.Cls, 'InteractivePopupBack') then
    O.Add('visible', N.Visible)
  else if SameText(N.Cls, 'Introduce') then
    O.Add('introduceNode', TJSONString.Create(N.IntroduceNode));

  if N.Script.Active or (N.Script.Code.Count > 0) then
  begin
    co := TJSONObject.Create;
    ScriptToJson(N.Script, co);
    O.Add('script', co);
  end;

  arr := TJSONArray.Create;
  for i := 0 to N.Children.Count - 1 do
  begin
    co := TJSONObject.Create;
    NodeToJson(TV2Node(N.Children[i]), co);
    arr.Add(co);
  end;
  O.Add('children', arr);
end;

procedure NodeFromJson(N: TV2Node; O: TJSONObject);
var
  arr: TJSONArray;
  i: Integer;
  sub: TStringList;
  item: TJSONData;
  child: TJSONObject;
  cn: TV2Node;
begin
  // N already carries class from parent/registration; refresh from json
  N.ID := Integer(JsonInt(O, 'id', N.ID));
  N.Cls := JsonStr(O, 'class', N.Cls);
  N.Text := JsonStr(O, 'text', '');
  N.Expanded := JsonBool(O, 'expanded', True);

  if SameText(N.Cls, 'Root') then
    N.Entry := JsonStr(O, 'entry', '')
  else if SameText(N.Cls, 'Interactive') then
  begin
    N.VisibledTitle := JsonBool(O, 'visibledTitle', False);
    JsonArrToStrings(JsonArr(O, 'originText'), N.OriginText);
    N.PrintTriggerInfo := JsonBool(O, 'printTriggerInfo', False);
    N.ActiveOriginTextIndex := Integer(JsonInt(O, 'activeOriginTextIndex', -1));
    N.ClearOriginTextTable;
    arr := JsonArr(O, 'originTextTable');
    if arr <> nil then
      for i := 0 to arr.Count - 1 do
      begin
        sub := TStringList.Create;
        if arr.Items[i].JSONType = jtArray then
          JsonArrToStrings(TJSONArray(arr.Items[i]), sub);
        N.OriginTextTable.Add(sub);
      end;
  end
  else if SameText(N.Cls, 'InteractiveSub') then
  begin
    N.UsesPopupJump := JsonBool(O, 'usesPopupJump', False);
    N.Jump := JsonStr(O, 'jump', '');
    N.Visible := JsonBool(O, 'visible', True);
    N.Detail := JsonStr(O, 'detail', '');
    N.UsedPlanJump := JsonBool(O, 'usedPlanJump', False);
    JsonArrToStrings(JsonArr(O, 'planJumpTable'), N.PlanJumpTable);
    N.ActivePlanIndex := Integer(JsonInt(O, 'activePlanIndex', -1));
    N.NoVisibleTimeCanShowEffect := JsonBool(O, 'noVisibleTimeCanShowEffect', False);
    N.LinkTaskProgress := Integer(JsonInt(O, 'linkTaskProgress', -1));
  end
  else if SameText(N.Cls, 'InteractivePopupBack') then
    N.Visible := JsonBool(O, 'visible', True)
  else if SameText(N.Cls, 'Introduce') then
    N.IntroduceNode := JsonStr(O, 'introduceNode', '');

  ScriptFromJson(N.Script, JsonObj(O, 'script'));

  arr := JsonArr(O, 'children');
  if arr <> nil then
    for i := 0 to arr.Count - 1 do
    begin
      item := arr.Items[i];
      if item.JSONType <> jtObject then
        Continue;
      child := TJSONObject(item);
      cn := TV2Node.Create(JsonStr(child, 'class', 'Base'), Integer(JsonInt(child, 'id', 0)));
      NodeFromJson(cn, child);
      N.Children.Add(cn);
    end;
end;

{ ================================= TV2Task ================================= }

constructor TV2Task.Create(const ACls: UTF8String; AID: Integer);
begin
  inherited Create;
  Cls := ACls;
  ID := AID;
  Visible := False;
  Extracted := False;
  Silence := False;
  Name := '';
  Flag := '';
  Text := '';
  Description := TStringList.Create;
  StateInformation := '';
  StateOpened := False;
  StateFinished := False;
  Log := TStringList.Create;
  UserVariants := THashVariantList.Create;
  Script := TV2Script.Create;
  EnabledTimer := False;
  TriggerCycle := 1;
  UsedTime := 0;
  Children := TList.Create;
end;

destructor TV2Task.Destroy;
begin
  Description.Free;
  Log.Free;
  UserVariants.Free;
  Script.Free;
  Children.Free;
  inherited Destroy;
end;

function TV2Task.AddChild(const ACls: UTF8String; AID: Integer): TV2Task;
begin
  Result := TV2Task.Create(ACls, AID);
  Children.Add(Result);
end;

procedure TaskToJson(T: TV2Task; O: TJSONObject);
var
  arr: TJSONArray;
  sub, vo: TJSONObject;
  names: TCore_StringList;
  i: Integer;
  v: Variant;
begin
  O.Add('class', TJSONString.Create(T.Cls));
  O.Add('id', T.ID);
  O.Add('visible', T.Visible);
  O.Add('extracted', T.Extracted);
  O.Add('silence', T.Silence);
  O.Add('name', TJSONString.Create(T.Name));
  O.Add('flag', TJSONString.Create(T.Flag));
  O.Add('text', TJSONString.Create(T.Text));
  O.Add('description', StringsToJsonArray(T.Description));
  O.Add('stateInformation', TJSONString.Create(T.StateInformation));
  O.Add('stateOpened', T.StateOpened);
  O.Add('stateFinished', T.StateFinished);
  O.Add('log', StringsToJsonArray(T.Log));
  if T.UserVariants.Count > 0 then
  begin
    vo := TJSONObject.Create;
    names := TCore_StringList.Create;
    try
      T.UserVariants.GetNameList(names);
      for i := 0 to names.Count - 1 do
      begin
        v := T.UserVariants[names[i]];
        vo.Add(UTF8String(names[i]), VariantToJson(v));
      end;
    finally
      names.Free;
    end;
    O.Add('userVariants', vo);
  end;
  sub := TJSONObject.Create;
  ScriptToJson(T.Script, sub);
  O.Add('script', sub);
  if SameText(T.Cls, 'ClockTimeBase') then
  begin
    sub := TJSONObject.Create;
    sub.Add('enabledTimer', T.EnabledTimer);
    sub.Add('triggerCycle', TJSONFloatNumber.Create(T.TriggerCycle));
    sub.Add('usedTime', TJSONFloatNumber.Create(T.UsedTime));
    O.Add('clock', sub);
  end;
  arr := TJSONArray.Create;
  for i := 0 to T.Children.Count - 1 do
  begin
    sub := TJSONObject.Create;
    TaskToJson(TV2Task(T.Children[i]), sub);
    arr.Add(sub);
  end;
  O.Add('children', arr);
end;

procedure TaskFromJson(T: TV2Task; O: TJSONObject);
var
  vo, co: TJSONObject;
  i: Integer;
  names: TCore_Strings;
  cn: TV2Task;
  item: TJSONData;
  child: TJSONObject;

  procedure ReadVariants(VO_: TJSONObject; dst: THashVariantList);
  var
    k: Integer;
    nm: UTF8String;
  begin
    if VO_ = nil then
      Exit;
    for k := 0 to VO_.Count - 1 do
    begin
      nm := VO_.Names[k];
      dst[UTF8String(nm)] := JsonToVariant(VO_.Items[k]);
    end;
  end;

begin
  T.Cls := JsonStr(O, 'class', T.Cls);
  T.ID := Integer(JsonInt(O, 'id', T.ID));
  T.Visible := JsonBool(O, 'visible', False);
  T.Extracted := JsonBool(O, 'extracted', False);
  T.Silence := JsonBool(O, 'silence', False);
  T.Name := JsonStr(O, 'name', '');
  T.Flag := JsonStr(O, 'flag', '');
  T.Text := JsonStr(O, 'text', '');
  JsonArrToStrings(JsonArr(O, 'description'), T.Description);
  T.StateInformation := JsonStr(O, 'stateInformation', '');
  T.StateOpened := JsonBool(O, 'stateOpened', False);
  T.StateFinished := JsonBool(O, 'stateFinished', False);
  JsonArrToStrings(JsonArr(O, 'log'), T.Log);
  T.UserVariants.Clear;
  ReadVariants(JsonObj(O, 'userVariants'), T.UserVariants);
  ScriptFromJson(T.Script, JsonObj(O, 'script'));
  co := JsonObj(O, 'clock');
  if SameText(T.Cls, 'ClockTimeBase') then
  begin
    T.EnabledTimer := JsonBool(co, 'enabledTimer', False);
    T.TriggerCycle := JsonDbl(co, 'triggerCycle', 1);
    T.UsedTime := JsonDbl(co, 'usedTime', 0);
  end;
  T.Children.Clear;
  if JsonArr(O, 'children') <> nil then
    for i := 0 to JsonArr(O, 'children').Count - 1 do
    begin
      item := JsonArr(O, 'children').Items[i];
      if item.JSONType <> jtObject then
        Continue;
      child := TJSONObject(item);
      cn := TV2Task.Create(JsonStr(child, 'class', '!Base'), Integer(JsonInt(child, 'id', 0)));
      TaskFromJson(cn, child);
      T.Children.Add(cn);
    end;
end;

{ ================================ TV2Number ================================ }

constructor TV2Number.Create;
begin
  inherited Create;
  Name := '';
  SymbolName := '';
  Description := '';
  DetailDescription := '';
  Origin := 0;
  Current := 0;
  Script := TV2Script.Create;
end;

destructor TV2Number.Destroy;
begin
  Script.Free;
  inherited Destroy;
end;

procedure NumberToJson(N: TV2Number; O: TJSONObject);
var
  so: TJSONObject;
begin
  O.Add('name', TJSONString.Create(N.Name));
  O.Add('symbolName', TJSONString.Create(N.SymbolName));
  O.Add('description', TJSONString.Create(N.Description));
  O.Add('detailDescription', TJSONString.Create(N.DetailDescription));
  O.Add('origin', VariantToJson(N.Origin));
  O.Add('current', VariantToJson(N.Current));
  if N.Script.Active or (N.Script.Code.Count > 0) then
  begin
    so := TJSONObject.Create;
    ScriptToJson(N.Script, so);
    O.Add('script', so);
  end;
end;

procedure NumberFromJson(N: TV2Number; O: TJSONObject);
begin
  N.Name := JsonStr(O, 'name', '');
  N.SymbolName := JsonStr(O, 'symbolName', N.Name);
  N.Description := JsonStr(O, 'description', '');
  N.DetailDescription := JsonStr(O, 'detailDescription', '');
  N.Origin := JsonToVariant(JsonGet(O, 'origin'));
  N.Current := JsonToVariant(JsonGet(O, 'current'));
  ScriptFromJson(N.Script, JsonObj(O, 'script'));
end;

{ =============================== TV2Project =============================== }

constructor TV2ScriptUnit.Create;
begin
  inherited Create;
  Name := '';
  Source := TStringList.Create;
end;

destructor TV2ScriptUnit.Destroy;
begin
  Source.Free;
  inherited Destroy;
end;

constructor TV2Project.Create;
begin
  inherited Create;
  Title := '';
  StateFilePrefix := '';
  Author := '';
  Web := '';
  Welcome := TStringList.Create;
  LicenseActivated := False;
  LicenseTitle := '';
  LicenseText := TStringList.Create;
  Root := TV2Node.Create('Root', 0);
  TaskRoot := TV2Task.Create('!Base', 0);
  Numbers := TList.Create;
  ResourceNames := TStringList.Create;
  ScriptUnits := TList.Create;
end;

destructor TV2Project.Destroy;
begin
  Welcome.Free;
  LicenseText.Free;
  Root.Free;
  TaskRoot.Free;
  while Numbers.Count > 0 do
  begin
    TV2Number(Numbers[0]).Free;
    Numbers.Delete(0);
  end;
  Numbers.Free;
  ResourceNames.Free;
  while ScriptUnits.Count > 0 do
  begin
    TV2ScriptUnit(ScriptUnits[0]).Free;
    ScriptUnits.Delete(0);
  end;
  ScriptUnits.Free;
  inherited Destroy;
end;

function TV2Project.AddNumber: TV2Number;
begin
  Result := TV2Number.Create;
  Numbers.Add(Result);
end;

procedure TV2Project.ClearNumbers;
var
  i: Integer;
begin
  for i := 0 to Numbers.Count - 1 do
    TV2Number(Numbers[i]).Free;
  Numbers.Clear;
end;

procedure TV2Project.SaveJsonTo(out s: UTF8String);
var
  rootObj, meta, lic: TJSONObject;
  arr: TJSONArray;
  i: Integer;
begin
  rootObj := TJSONObject.Create;
  try
    rootObj.Add('schema', TJSONString.Create(V2_SCHEMA_NAME));
    rootObj.Add('schemaVersion', V2_SCHEMA_VERSION);

    meta := TJSONObject.Create;
    meta.Add('title', TJSONString.Create(Title));
    meta.Add('stateFilePrefix', TJSONString.Create(StateFilePrefix));
    meta.Add('author', TJSONString.Create(Author));
    meta.Add('web', TJSONString.Create(Web));
    meta.Add('welcome', StringsToJsonArray(Welcome));
    rootObj.Add('meta', meta);

    lic := TJSONObject.Create;
    lic.Add('activated', LicenseActivated);
    lic.Add('title', TJSONString.Create(LicenseTitle));
    lic.Add('text', StringsToJsonArray(LicenseText));
    rootObj.Add('license', lic);

    rootObj.Add('root', TJSONObject.Create);
    NodeToJson(Root, TJSONObject(rootObj.Find('root')));

    rootObj.Add('tasks', TJSONObject.Create);
    TaskToJson(TaskRoot, TJSONObject(rootObj.Find('tasks')));

    arr := TJSONArray.Create;
    for i := 0 to Numbers.Count - 1 do
    begin
      meta := TJSONObject.Create;
      NumberToJson(TV2Number(Numbers[i]), meta);
      arr.Add(meta);
    end;
    rootObj.Add('numbers', arr);

    rootObj.Add('resources', StringsToJsonArray(ResourceNames));

    arr := TJSONArray.Create;
    for i := 0 to ScriptUnits.Count - 1 do
    begin
      meta := TJSONObject.Create;
      meta.Add('name', TJSONString.Create(TV2ScriptUnit(ScriptUnits[i]).Name));
      meta.Add('source', StringsToJsonArray(TV2ScriptUnit(ScriptUnits[i]).Source));
      arr.Add(meta);
    end;
    rootObj.Add('scriptUnits', arr);

    s := rootObj.FormatJSON(DefaultFormat, 2);
  finally
    rootObj.Free;
  end;
end;

procedure TV2Project.SaveJsonFile(const FileName: UTF8String);
const
  UTF8_BOM: array[0..2] of Byte = ($EF, $BB, $BF);
  EOL: array[0..1] of Byte = ($0D, $0A);
var
  fs: TFileStream;
  s: UTF8String;
begin
  SaveJsonTo(s);
  fs := TFileStream.Create(FileName, fmCreate);
  try
    fs.WriteBuffer(UTF8_BOM[0], SizeOf(UTF8_BOM));
    if Length(s) > 0 then
      fs.WriteBuffer(s[1], Length(s));
    fs.WriteBuffer(EOL[0], SizeOf(EOL));
  finally
    fs.Free;
  end;
end;

procedure TV2Project.LoadJsonFrom(const s: UTF8String);
var
  j: TJSONData;
  rootObj, meta, lic: TJSONObject;
  arr: TJSONArray;
  i: Integer;
  n: TV2Number;
  numObj: TJSONObject;
  su: TV2ScriptUnit;
begin
  j := GetJSON(s);
  if j = nil then
    raise Exception.Create('invalid json');
  try
    if j.JSONType <> jtObject then
      raise Exception.Create('project json root must be object');
    rootObj := TJSONObject(j);
    if JsonStr(rootObj, 'schema') <> V2_SCHEMA_NAME then
      raise Exception.Create('unexpected project schema: ' + string(JsonStr(rootObj, 'schema')));
    if JsonInt(rootObj, 'schemaVersion', 0) <> V2_SCHEMA_VERSION then
      raise Exception.Create('unsupported schemaVersion');

    meta := JsonObj(rootObj, 'meta');
    Title := JsonStr(meta, 'title', '');
    StateFilePrefix := JsonStr(meta, 'stateFilePrefix', '');
    Author := JsonStr(meta, 'author', '');
    Web := JsonStr(meta, 'web', '');
    Welcome.Clear;
    JsonArrToStrings(JsonArr(meta, 'welcome'), Welcome);

    lic := JsonObj(rootObj, 'license');
    LicenseActivated := JsonBool(lic, 'activated', False);
    LicenseTitle := JsonStr(lic, 'title', '');
    LicenseText.Clear;
    JsonArrToStrings(JsonArr(lic, 'text'), LicenseText);

    Root.Free;
    Root := TV2Node.Create(JsonStr(JsonObj(rootObj, 'root'), 'class', 'Root'), 0);
    NodeFromJson(Root, JsonObj(rootObj, 'root'));

    TaskRoot.Free;
    TaskRoot := TV2Task.Create(JsonStr(JsonObj(rootObj, 'tasks'), 'class', '!Base'), 0);
    TaskFromJson(TaskRoot, JsonObj(rootObj, 'tasks'));

    ClearNumbers;
    arr := JsonArr(rootObj, 'numbers');
    if arr <> nil then
      for i := 0 to arr.Count - 1 do
      begin
        if arr.Items[i].JSONType <> jtObject then
          Continue;
        numObj := TJSONObject(arr.Items[i]);
        n := AddNumber;
        NumberFromJson(n, numObj);
      end;

    ResourceNames.Clear;
    JsonArrToStrings(JsonArr(rootObj, 'resources'), ResourceNames);

    while ScriptUnits.Count > 0 do
    begin
      TV2ScriptUnit(ScriptUnits[0]).Free;
      ScriptUnits.Delete(0);
    end;
    arr := JsonArr(rootObj, 'scriptUnits');
    if arr <> nil then
      for i := 0 to arr.Count - 1 do
      begin
        if arr.Items[i].JSONType <> jtObject then
          Continue;
        numObj := TJSONObject(arr.Items[i]);
        su := TV2ScriptUnit.Create;
        su.Name := JsonStr(numObj, 'name', '');
        JsonArrToStrings(JsonArr(numObj, 'source'), su.Source);
        ScriptUnits.Add(su);
      end;
  finally
    j.Free;
  end;
end;

procedure TV2Project.LoadJsonFile(const FileName: UTF8String);
var
  fs: TFileStream;
  data: RawByteString;
  s: UTF8String;
  sz: Int64;
begin
  fs := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
  try
    sz := fs.Size;
    SetLength(data, sz);
    if sz > 0 then
      fs.ReadBuffer(data[1], sz);
  finally
    fs.Free;
  end;
  if (Length(data) >= 3) and (data[1] = #$EF) and (data[2] = #$BB) and (data[3] = #$BF) then
    Delete(data, 1, 3);
  SetString(s, PAnsiChar(data), Length(data));
  LoadJsonFrom(s);
end;

{ ============================ package writing ============================== }

type
  TCoreStringsHelper = class
  public
    class function FromList(L: TStrings): TCore_StringList;
  end;

class function TCoreStringsHelper.FromList(L: TStrings): TCore_StringList;
var
  i: Integer;
begin
  Result := TCore_StringList.Create;
  if L <> nil then
    for i := 0 to L.Count - 1 do
      Result.Add(SysStr(UTF8String(L[i])));
end;

procedure WriteDfeStrings(df: TDFE; L: TStrings);
var
  cs: TCore_StringList;
begin
  cs := TCoreStringsHelper.FromList(L);
  try
    df.WriteStrings(cs);
  finally
    cs.Free;
  end;
end;

procedure BuildNodeDfe(df: TDFE; N: TV2Node);
var
  i: Integer;
  sub: TDFE;
  sl: TCore_StringList;
begin
  df.WriteString(SysStr(N.Cls));
  df.WriteInteger(N.Children.Count);
  df.WriteInteger(N.ID);
  df.WriteString(SysStr(N.Text));

  if SameText(N.Cls, 'Root') then
  begin
    df.WriteString(SysStr(N.Entry));
  end
  else if SameText(N.Cls, 'Interactive') then
  begin
    df.WriteBool(N.VisibledTitle);
    WriteDfeStrings(df, N.OriginText);
    df.WriteBool(N.PrintTriggerInfo);
    df.WriteInteger(N.ActiveOriginTextIndex);
    df.WriteInteger(N.OriginTextTable.Count);
    for i := 0 to N.OriginTextTable.Count - 1 do
    begin
      sl := TCoreStringsHelper.FromList(TStrings(N.OriginTextTable[i]));
      try
        df.WriteStrings(sl);
      finally
        sl.Free;
      end;
    end;
  end
  else if SameText(N.Cls, 'InteractiveSub') then
  begin
    df.WriteBool(N.UsesPopupJump);
    df.WriteString(SysStr(N.Jump));
    df.WriteBool(N.Visible);
    df.WriteString(SysStr(N.Detail));
    df.WriteBool(N.UsedPlanJump);
    WriteDfeStrings(df, N.PlanJumpTable);
    df.WriteInteger(N.ActivePlanIndex);
    df.WriteBool(N.NoVisibleTimeCanShowEffect);
    df.WriteInteger(N.LinkTaskProgress);
  end
  else if SameText(N.Cls, 'InteractivePopupBack') then
  begin
    df.WriteBool(N.Visible);
  end
  else if SameText(N.Cls, 'Introduce') then
  begin
    df.WriteString(SysStr(N.IntroduceNode));
  end;
  // Container / Base / !Base: only the base fields

  for i := 0 to N.Children.Count - 1 do
  begin
    sub := TDFE.Create;
    try
      BuildNodeDfe(sub, TV2Node(N.Children[i]));
      df.WriteDataFrame(sub);
    finally
      sub.Free;
    end;
  end;
end;

procedure BuildTaskDfe(df: TDFE; T: TV2Task);
var
  i: Integer;
  sub: TDFE;
begin
  df.WriteString(SysStr(T.Cls));
  df.WriteInteger(T.Children.Count);
  df.WriteInteger(T.ID);
  df.WriteBool(T.Visible);
  df.WriteBool(T.Extracted);
  df.WriteBool(T.Silence);
  df.WriteString(SysStr(T.Name));
  df.WriteString(SysStr(T.Flag));
  df.WriteString(SysStr(T.Text));
  WriteDfeStrings(df, T.Description);
  df.WriteString(SysStr(T.StateInformation));
  df.WriteBool(T.StateOpened);
  df.WriteBool(T.StateFinished);
  WriteDfeStrings(df, T.Log);
  df.WriteVariantList(T.UserVariants);
  if SameText(T.Cls, 'ClockTimeBase') then
  begin
    df.WriteBool(T.EnabledTimer);
    df.WriteDouble(T.TriggerCycle);
    df.WriteDouble(T.UsedTime);
  end;

  for i := 0 to T.Children.Count - 1 do
  begin
    sub := TDFE.Create;
    try
      BuildTaskDfe(sub, TV2Task(T.Children[i]));
      df.WriteDataFrame(sub);
    finally
      sub.Free;
    end;
  end;
end;

procedure BuildNumberStream(P: TV2Project; Stream: TCore_Stream);
var
  df: TDFE;
  i: Integer;
  n: TV2Number;
begin
  df := TDFE.Create;
  try
    for i := 0 to P.Numbers.Count - 1 do
    begin
      n := TV2Number(P.Numbers[i]);
      df.WriteString(SysStr(n.Name));
      df.WriteString(SysStr(n.SymbolName));
      df.WriteString(SysStr(n.Description));
      df.WriteString(SysStr(n.DetailDescription));
      df.WriteVariant(n.Origin);
      df.WriteVariant(n.Current);
    end;
    df.EncodeTo(Stream);
  finally
    df.Free;
  end;
end;

procedure BuildResourceStream(const ResourcesDir: UTF8String; P: TV2Project; Stream: TCore_Stream);
var
  dbEng: TObjectDataManager;
  i: Integer;
  fn: UTF8String;
  fm: TFileStream;
  im: TItemStream;
begin
  dbEng := TObjectDataManager.CreateAsStream(Stream, '', 0, False, True, False);
  try
    if DirectoryExists(ResourcesDir) then
      for i := 0 to P.ResourceNames.Count - 1 do
      begin
        fn := IncludeTrailingPathDelimiter(ResourcesDir) + UTF8String(P.ResourceNames[i]);
        if not FileExists(fn) then
          Continue;
        fm := TFileStream.Create(fn, fmOpenRead or fmShareDenyWrite);
        try
          im := TItemStream.Create(dbEng, '/', SysStr(UTF8String(P.ResourceNames[i])));
          try
            im.CopyFrom(fm, fm.Size);
          finally
            im.Free;
          end;
        finally
          fm.Free;
        end;
      end;
    dbEng.UpdateIO;
  finally
    dbEng.Free;
  end;
end;

procedure TV2Project.Pack(const ResourcesDir: UTF8String; Output: TCore_Stream);
var
  nodeMS, taskMS, numMS, resMS, ms: TMS64;
  df, pack: TDFE;
  asize: Integer;
  zs: TCompressionStream;
  jsonBytes: UTF8String;
  magic: array[0..7] of AnsiChar;
  jsonLen: Integer;
begin
  nodeMS := TMS64.Create;
  taskMS := TMS64.Create;
  numMS := TMS64.Create;
  resMS := TMS64.Create;
  ms := TMS64.Create;
  df := TDFE.Create;
  pack := TDFE.Create;
  try
    BuildNodeDfe(df, Root);
    df.EncodeTo(nodeMS);
    df.Clear;

    BuildTaskDfe(df, TaskRoot);
    df.EncodeTo(taskMS);
    df.Clear;

    BuildNumberStream(Self, numMS);

    BuildResourceStream(ResourcesDir, Self, resMS);

    nodeMS.Position := 0;
    taskMS.Position := 0;
    numMS.Position := 0;
    resMS.Position := 0;
    pack.WriteStream(nodeMS);
    pack.WriteStream(taskMS);
    pack.WriteStream(numMS);
    pack.WriteStream(resMS);
    pack.WriteString(SysStr(Title));
    pack.WriteString(SysStr(StateFilePrefix));
    pack.WriteString(SysStr(Author));
    pack.WriteString(SysStr(Web));
    WriteDfeStrings(pack, Welcome);

    pack.EncodeTo(ms);
    asize := ms.Size;
    Output.WriteBuffer(asize, SizeOf(Integer));
    ms.Position := 0;
    zs := TCompressionStream.Create(Output);
    try
      zs.CopyFrom(ms, ms.Size);
    finally
      zs.Free;
    end;
    { Modern trailer: keep the legacy compressed package untouched for the old
      runtime, then append the original v2 JSON (scripts included) so the FPC
      runner can rebuild the PascalScript runtime when opening a .ctxpkg. }
    SaveJsonTo(jsonBytes);
    magic[0] := 'Z'; magic[1] := 'C'; magic[2] := 'T'; magic[3] := 'X';
    magic[4] := '2'; magic[5] := 'J'; magic[6] := 'P'; magic[7] := 'K';
    jsonLen := Length(jsonBytes);
    if jsonLen > 0 then
      Output.WriteBuffer(jsonBytes[1], jsonLen);
    Output.WriteBuffer(magic[0], 8);
    Output.WriteBuffer(jsonLen, SizeOf(Integer));
    if Output is TMemoryStream then
      Output.Position := 0;
  finally
    pack.Free;
    df.Free;
    ms.Free;
    resMS.Free;
    numMS.Free;
    taskMS.Free;
    nodeMS.Free;
  end;
end;

end.