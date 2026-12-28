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
  SysUtils, Classes, Variants, Math,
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
    OriginTextStyles: TStringList; // per OriginText line: normal|highlight|muted
    OriginTextIcons: TStringList;  // per OriginText line: optional icon image
    { InteractiveSub / InteractivePopupBack }
    UsesPopupJump: Boolean;
    Jump: UTF8String;
    Visible: Boolean;
    Detail: UTF8String;
    UsedPlanJump: Boolean;
    PlanJumpTable: TStringList;
    ActivePlanIndex: Integer;
    ChoiceColumns: Integer;    // Interactive: per-chapter buttons per row (0 inherit appearance)
    NoVisibleTimeCanShowEffect: Boolean;
    LinkTaskProgress: Integer;
    { Introduce }
    IntroduceNode: UTF8String;
    { Rich media / interaction extensions (optional, v2 additive) }
    Images: TStringList;      // images shown when this node enters the stage
    Videos: TStringList;      // simple video messages played inline
    Bgm: UTF8String;          // background music cue (resource name or cue key)
    Sound: UTF8String;        // one-shot sound cue
    Menu: UTF8String;         // submenu id opened automatically on entry
    Battle: UTF8String;       // battle id started on entry
    TimeoutSeconds: Integer;  // template total time limit (0 = none); auto exit when reached
    TimeoutJump: UTF8String;  // node jump target after timeout (empty = stay)
    TimeoutText: UTF8String;  // message shown when timed out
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
    DisplayMode: UTF8String; // value | progress | pie | toggle | image
    RangeMin: Double;
    RangeMax: Double;
    ImageOn: UTF8String;
    ImageOff: UTF8String;
    OnText: UTF8String;
    OffText: UTF8String;
    Script: TV2Script;
    constructor Create;
    destructor Destroy; override;
  end;

  TV2AudioConfig = class
  public
    Bgm: UTF8String;
    Click: UTF8String;
    Sounds: TStringList; // key=value
    constructor Create;
    destructor Destroy; override;
    function Resolve(const Cue: UTF8String): UTF8String;
  end;

  TV2MenuItem = class
  public
    ID: UTF8String;
    Text: UTF8String;
    Detail: UTF8String;
    Icon: UTF8String;
    Action: UTF8String; // callback | jump | menu | battle | close | sound
    Callback: UTF8String;
    Value: UTF8String;
    Jump: UTF8String;
    MenuID: UTF8String;
    BattleID: UTF8String;
    Sound: UTF8String;
    Disabled: Boolean;
    constructor Create;
  end;

  TV2MenuDef = class
  public
    ID: UTF8String;
    Title: UTF8String;
    Subtitle: UTF8String;
    DefaultID: UTF8String;      // item id chosen automatically on timeout
    TimeoutSeconds: Integer;    // per-question timeout (0 = no auto default)
    Compact: Boolean;           // compact answer buttons for mini-games
    DisplayMode: UTF8String;    // half (bottom sheet, feed stays visible) | full (fullscreen, no feed posts)
    QuestionImage: UTF8String;  // optional question media (resource file name)
    QuestionVideo: UTF8String;
    QuestionSound: UTF8String;
    Accent: UTF8String;         // template accent merged over the active UI skin
    Items: TList; // of TV2MenuItem
    constructor Create;
    destructor Destroy; override;
    function AddItem: TV2MenuItem;
    function FindItem(const AID: UTF8String): TV2MenuItem;
  end;

  TV2BattleSide = class
  public
    Name: UTF8String;
    Title: UTF8String;
    Icon: UTF8String;
    HP: Integer;
    Atk: Integer;
    Def: Integer;
    Qi: Integer;
    Speed: Integer;
    Crit: Integer;
    constructor Create;
  end;

  TV2BattleDef = class
  public
    ID: UTF8String;
    Title: UTF8String;
    Mode: UTF8String; // duel | tactical | quick
    Description: UTF8String;
    Intro: UTF8String;
    Seed: Integer;
    MaxRounds: Integer;
    AllowFlee: Boolean;
    DefaultAction: UTF8String;  // auto action when the turn timer expires
    TurnSeconds: Integer;       // real-time per-turn timeout (0 = wait forever)
    TotalSeconds: Integer;      // whole-battle safety timeout (0 = none)
    WinCallback: UTF8String;
    LoseCallback: UTF8String;
    FleeCallback: UTF8String;
    WinText: UTF8String;
    LoseText: UTF8String;
    FleeText: UTF8String;
    Accent: UTF8String;         // template accent merged over the active UI skin
    Player: TV2BattleSide;
    Enemy: TV2BattleSide;
    constructor Create;
    destructor Destroy; override;
  end;

  TV2Appearance = class
  public
    Skin: UTF8String;
    Bg: UTF8String;
    Surface: UTF8String;
    Card: UTF8String;
    Accent: UTF8String;
    AccentText: UTF8String;
    TextColor: UTF8String;
    Muted: UTF8String;
    Border: UTF8String;
    ButtonBg: UTF8String;
    ButtonText: UTF8String;
    BackgroundImage: UTF8String;
    BackgroundDim: Integer;
    ButtonScale: Integer;
    MinButtonHeight: Integer;
    ChoiceColumns: Integer;     // main-screen action buttons per row: 1 | 2 | 3
    TaskPanelSide: UTF8String;  // task toggle side: left | right
    constructor Create;
    procedure ResetPreset(const AName: UTF8String);
    procedure Assign(Source: TV2Appearance);
    function IsDefault: Boolean;
  end;

  TV2AppearancePresetInfo = record
    ID: UTF8String;
    Caption: UTF8String;
  end;

  TV2Project = class
  public
    Title: UTF8String;
    StateFilePrefix: UTF8String;
    Author: UTF8String;
    Web: UTF8String;
    ClickHistoryEnabled: Boolean;
    Welcome: TStringList;
    LicenseActivated: Boolean;
    LicenseTitle: UTF8String;
    LicenseText: TStringList;
    Audio: TV2AudioConfig;
    Appearance: TV2Appearance;
    Menus: TList; // of TV2MenuDef
    Battles: TList; // of TV2BattleDef
    Root: TV2Node;
    TaskRoot: TV2Task;
    Numbers: TList; // of TV2Number
    ResourceNames: TStringList; // sorted file names inside resources/
    ScriptUnits: TList; // of TV2ScriptUnit - legacy project script library units (*.pas)
    function FindMenu(const ID: UTF8String): TV2MenuDef;
    function FindBattle(const ID: UTF8String): TV2BattleDef;
    function AddMenu(const ID: UTF8String): TV2MenuDef;
    function AddBattle(const ID: UTF8String): TV2BattleDef;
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

  { Appearance / UI skin helpers. }
  function IsHexColor(const S: UTF8String): Boolean;
  function AppearancePresetCount: Integer;
  function AppearancePresetInfo(AIndex: Integer): TV2AppearancePresetInfo;
  function AppearancePresetExists(const AName: UTF8String): Boolean;

  { Project-level rich interaction sections (audio / menus / battles / appearance).
    Kind accepts 'audio', 'menus', 'battles' or 'appearance'. Text is UTF-8 JSON. }
  function ProjectExtrasToJsonText(P: TV2Project; const Kind: UTF8String): string;
  function ValidateProjectExtrasJsonText(const Kind, Text: UTF8String;
    out ErrMsg: string): Boolean;
  procedure ApplyProjectExtrasFromJsonText(P: TV2Project;
    const Kind, Text: UTF8String; out ErrMsg: string);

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
  OriginTextStyles := TStringList.Create;
  OriginTextIcons := TStringList.Create;
  UsesPopupJump := False;
  Jump := '';
  Visible := True;
  Detail := '';
  UsedPlanJump := False;
  PlanJumpTable := TStringList.Create;
  ActivePlanIndex := -1;
  ChoiceColumns := 0;
  NoVisibleTimeCanShowEffect := False;
  LinkTaskProgress := -1;
  IntroduceNode := '';
  Images := TStringList.Create;
  Videos := TStringList.Create;
  Bgm := '';
  Sound := '';
  Menu := '';
  Battle := '';
  TimeoutSeconds := 0;
  TimeoutJump := '';
  TimeoutText := '';
  Script := TV2Script.Create;
  Children := TList.Create;
end;

destructor TV2Node.Destroy;
begin
  ClearOriginTextTable;
  OriginTextTable.Free;
  OriginText.Free;
  OriginTextStyles.Free;
  OriginTextIcons.Free;
  PlanJumpTable.Free;
  Images.Free;
  Videos.Free;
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
    if N.ChoiceColumns > 0 then O.Add('choiceColumns', N.ChoiceColumns);
    arr := TJSONArray.Create;
    for i := 0 to N.OriginTextTable.Count - 1 do
      arr.Add(StringsToJsonArray(TStrings(N.OriginTextTable[i])));
    O.Add('originTextTable', arr);
    if N.OriginTextStyles.Count > 0 then
      O.Add('originTextStyles', StringsToJsonArray(N.OriginTextStyles));
    if N.OriginTextIcons.Count > 0 then
      O.Add('originTextIcons', StringsToJsonArray(N.OriginTextIcons));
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

  if N.Images.Count > 0 then
    O.Add('images', StringsToJsonArray(N.Images));
  if N.Videos.Count > 0 then
    O.Add('videos', StringsToJsonArray(N.Videos));
  if N.Bgm <> '' then
    O.Add('bgm', TJSONString.Create(N.Bgm));
  if N.Sound <> '' then
    O.Add('sound', TJSONString.Create(N.Sound));
  if N.Menu <> '' then
    O.Add('menu', TJSONString.Create(N.Menu));
  if N.Battle <> '' then
    O.Add('battle', TJSONString.Create(N.Battle));
  if N.TimeoutSeconds > 0 then
    O.Add('timeoutSeconds', N.TimeoutSeconds);
  if N.TimeoutJump <> '' then
    O.Add('timeoutJump', TJSONString.Create(N.TimeoutJump));
  if N.TimeoutText <> '' then
    O.Add('timeoutText', TJSONString.Create(N.TimeoutText));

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
    N.ChoiceColumns := EnsureRange(Integer(JsonInt(O, 'choiceColumns', 0)), 0, 3);
    N.OriginTextStyles.Clear;
    JsonArrToStrings(JsonArr(O, 'originTextStyles'), N.OriginTextStyles);
    N.OriginTextIcons.Clear;
    JsonArrToStrings(JsonArr(O, 'originTextIcons'), N.OriginTextIcons);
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

  N.Bgm := JsonStr(O, 'bgm', '');
  N.Sound := JsonStr(O, 'sound', '');
  N.Menu := JsonStr(O, 'menu', '');
  N.Battle := JsonStr(O, 'battle', '');
  N.TimeoutSeconds := Integer(JsonInt(O, 'timeoutSeconds', 0));
  N.TimeoutJump := JsonStr(O, 'timeoutJump', '');
  N.TimeoutText := JsonStr(O, 'timeoutText', '');
  N.Images.Clear;
  JsonArrToStrings(JsonArr(O, 'images'), N.Images);
  N.Videos.Clear;
  JsonArrToStrings(JsonArr(O, 'videos'), N.Videos);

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
  DisplayMode := 'value';
  RangeMin := 0;
  RangeMax := 100;
  ImageOn := '';
  ImageOff := '';
  OnText := '开';
  OffText := '关';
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
  if Trim(string(N.DisplayMode)) <> '' then
    O.Add('displayMode', TJSONString.Create(N.DisplayMode));
  O.Add('rangeMin', TJSONFloatNumber.Create(N.RangeMin));
  O.Add('rangeMax', TJSONFloatNumber.Create(N.RangeMax));
  if Trim(string(N.ImageOn)) <> '' then O.Add('imageOn', TJSONString.Create(N.ImageOn));
  if Trim(string(N.ImageOff)) <> '' then O.Add('imageOff', TJSONString.Create(N.ImageOff));
  if Trim(string(N.OnText)) <> '' then O.Add('onText', TJSONString.Create(N.OnText));
  if Trim(string(N.OffText)) <> '' then O.Add('offText', TJSONString.Create(N.OffText));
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
  N.DisplayMode := LowerCase(Trim(string(JsonStr(O, 'displayMode', 'value'))));
  if N.DisplayMode = '' then N.DisplayMode := 'value';
  if (N.DisplayMode <> 'value') and (N.DisplayMode <> 'progress') and
     (N.DisplayMode <> 'pie') and (N.DisplayMode <> 'toggle') and
     (N.DisplayMode <> 'image') then N.DisplayMode := 'value';
  N.RangeMin := 0;
  N.RangeMax := 100;
  if JsonGet(O, 'rangeMin') <> nil then N.RangeMin := JsonGet(O, 'rangeMin').AsFloat;
  if JsonGet(O, 'rangeMax') <> nil then N.RangeMax := JsonGet(O, 'rangeMax').AsFloat;
  if N.RangeMax <= N.RangeMin then N.RangeMax := N.RangeMin + 100;
  N.ImageOn := JsonStr(O, 'imageOn', '');
  N.ImageOff := JsonStr(O, 'imageOff', '');
  N.OnText := JsonStr(O, 'onText', '开');
  N.OffText := JsonStr(O, 'offText', '关');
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

{ ---------------- additive rich interaction definitions ---------------- }

constructor TV2AudioConfig.Create;
begin
  inherited Create;
  Bgm := '';
  Click := '';
  Sounds := TStringList.Create;
end;

destructor TV2AudioConfig.Destroy;
begin
  Sounds.Free;
  inherited Destroy;
end;

function TV2AudioConfig.Resolve(const Cue: UTF8String): UTF8String;
var
  i: Integer;
  line: UTF8String;
  p: Integer;
begin
  Result := Cue;
  if Cue = '' then Exit;
  for i := 0 to Sounds.Count - 1 do
  begin
    line := UTF8String(Sounds[i]);
    p := Pos('=', line);
    if p > 0 then
      if Copy(line, 1, p - 1) = Cue then
        Exit(Copy(line, p + 1, MaxInt));
  end;
end;

constructor TV2MenuItem.Create;
begin
  inherited Create;
  ID := '';
  Text := '';
  Detail := '';
  Icon := '';
  Action := 'callback';
  Callback := '';
  Value := '';
  Jump := '';
  MenuID := '';
  BattleID := '';
  Sound := '';
  Disabled := False;
end;

constructor TV2MenuDef.Create;
begin
  inherited Create;
  ID := '';
  Title := '';
  Subtitle := '';
  DefaultID := '';
  TimeoutSeconds := 0;
  Compact := False;
  DisplayMode := 'half';
  QuestionImage := '';
  QuestionVideo := '';
  QuestionSound := '';
  Accent := '';
  Items := TList.Create;
end;

destructor TV2MenuDef.Destroy;
begin
  while Items.Count > 0 do
  begin
    TV2MenuItem(Items[0]).Free;
    Items.Delete(0);
  end;
  Items.Free;
  inherited Destroy;
end;

function TV2MenuDef.AddItem: TV2MenuItem;
begin
  Result := TV2MenuItem.Create;
  Items.Add(Result);
end;

function TV2MenuDef.FindItem(const AID: UTF8String): TV2MenuItem;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to Items.Count - 1 do
    if TV2MenuItem(Items[i]).ID = AID then
      Exit(TV2MenuItem(Items[i]));
end;

constructor TV2BattleSide.Create;
begin
  inherited Create;
  Name := '';
  Title := '';
  Icon := '';
  HP := 100;
  Atk := 12;
  Def := 4;
  Qi := 50;
  Speed := 10;
  Crit := 8;
end;

constructor TV2BattleDef.Create;
begin
  inherited Create;
  ID := '';
  Title := '';
  Mode := 'duel';
  Description := '';
  Intro := '';
  Seed := 20261228;
  MaxRounds := 30;
  AllowFlee := True;
  DefaultAction := '';
  TurnSeconds := 0;
  TotalSeconds := 0;
  WinCallback := '';
  LoseCallback := '';
  FleeCallback := '';
  WinText := '';
  LoseText := '';
  FleeText := '';
  Accent := '';
  Player := TV2BattleSide.Create;
  Enemy := TV2BattleSide.Create;
end;

destructor TV2BattleDef.Destroy;
begin
  Player.Free;
  Enemy.Free;
  inherited Destroy;
end;

function TV2Project.FindMenu(const ID: UTF8String): TV2MenuDef;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to Menus.Count - 1 do
    if TV2MenuDef(Menus[i]).ID = ID then
      Exit(TV2MenuDef(Menus[i]));
end;

function TV2Project.FindBattle(const ID: UTF8String): TV2BattleDef;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to Battles.Count - 1 do
    if TV2BattleDef(Battles[i]).ID = ID then
      Exit(TV2BattleDef(Battles[i]));
end;

function TV2Project.AddMenu(const ID: UTF8String): TV2MenuDef;
begin
  Result := TV2MenuDef.Create;
  Result.ID := ID;
  Menus.Add(Result);
end;

function TV2Project.AddBattle(const ID: UTF8String): TV2BattleDef;
begin
  Result := TV2BattleDef.Create;
  Result.ID := ID;
  Battles.Add(Result);
end;

procedure AudioToJson(A: TV2AudioConfig; O: TJSONObject);
var
  so: TJSONObject;
  i, p: Integer;
  line: UTF8String;
begin
  if A = nil then Exit;
  if A.Bgm <> '' then O.Add('bgm', TJSONString.Create(A.Bgm));
  if A.Click <> '' then O.Add('click', TJSONString.Create(A.Click));
  if A.Sounds.Count > 0 then
  begin
    so := TJSONObject.Create;
    for i := 0 to A.Sounds.Count - 1 do
    begin
      line := UTF8String(A.Sounds[i]);
      p := Pos('=', line);
      if p > 0 then
        so.Add(string(Copy(line, 1, p - 1)), TJSONString.Create(Copy(line, p + 1, MaxInt)));
    end;
    O.Add('sounds', so);
  end;
end;

procedure AudioFromJson(A: TV2AudioConfig; O: TJSONObject);
var
  so: TJSONObject;
  d: TJSONData;
  i: Integer;
begin
  A.Bgm := JsonStr(O, 'bgm', '');
  A.Click := JsonStr(O, 'click', '');
  A.Sounds.Clear;
  so := JsonObj(O, 'sounds');
  if so <> nil then
    for i := 0 to so.Count - 1 do
    begin
      d := so.Items[i];
      if d.JSONType = jtString then
        A.Sounds.Add(string(UTF8String(so.Names[i])) + '=' + string(UTF8String(d.AsString)));
    end;
end;


{ ============================== appearance ================================= }

const
  AppPresetCount = 5;

type
  TAppPresetRec = record
    ID, Caption, Bg, Surface, Card, Accent, AccentText, TextColor, Muted, Border, ButtonBg, ButtonText: UTF8String;
  end;

const
  AppPresets: array[0..AppPresetCount - 1] of TAppPresetRec = (
    (ID: 'ink-dark'; Caption: '墨夜';
     Bg: '#080706'; Surface: '#17130f'; Card: '#1e1a15'; Accent: '#f59e0b'; AccentText: '#1a130b';
     TextColor: '#f3e8d6'; Muted: '#b9a790'; Border: '#3b3026'; ButtonBg: '#2a1f12'; ButtonText: '#ffe4b0'),
    (ID: 'paper-light'; Caption: '宣纸';
     Bg: '#e9e0d2'; Surface: '#fff9ef'; Card: '#fffaf0'; Accent: '#b45309'; AccentText: '#fffaf0';
     TextColor: '#2e251b'; Muted: '#74614e'; Border: '#d7c7b0'; ButtonBg: '#fff7e8'; ButtonText: '#5a3410'),
    (ID: 'jade'; Caption: '青玉';
     Bg: '#081310'; Surface: '#0f1e1a'; Card: '#142621'; Accent: '#4fd1a5'; AccentText: '#06130f';
     TextColor: '#e6f5ef'; Muted: '#91b3a8'; Border: '#27443c'; ButtonBg: '#183029'; ButtonText: '#c9f5e5'),
    (ID: 'crimson'; Caption: '朱砂';
     Bg: '#150a0a'; Surface: '#221110'; Card: '#2b1614'; Accent: '#ff6b5e'; AccentText: '#1c0807';
     TextColor: '#fbe9e4'; Muted: '#c4a09a'; Border: '#4c2a26'; ButtonBg: '#381c19'; ButtonText: '#ffd9d2'),
    (ID: 'ocean'; Caption: '沧澜';
     Bg: '#081120'; Surface: '#0f1b2e'; Card: '#15253c'; Accent: '#64b5ff'; AccentText: '#06111f';
     TextColor: '#e8f1fb'; Muted: '#99b2cf'; Border: '#2a4160'; ButtonBg: '#1b304c'; ButtonText: '#d2e8ff')
  );

function IsHexColor(const S: UTF8String): Boolean;
var
  t: string;
  i: Integer;
  c: Char;
begin
  Result := False;
  t := Trim(string(S));
  if Length(t) = 4 then
  begin
    for i := 2 to 4 do
    begin
      c := t[i];
      if not (((c >= '0') and (c <= '9')) or ((c >= 'a') and (c <= 'f')) or ((c >= 'A') and (c <= 'F'))) then Exit;
    end;
    Result := t[1] = '#';
  end
  else if Length(t) = 7 then
  begin
    if t[1] <> '#' then Exit;
    for i := 2 to 7 do
    begin
      c := t[i];
      if not (((c >= '0') and (c <= '9')) or ((c >= 'a') and (c <= 'f')) or ((c >= 'A') and (c <= 'F'))) then Exit;
    end;
    Result := True;
  end;
end;

function AppearancePresetCount: Integer;
begin
  Result := AppPresetCount;
end;

function AppearancePresetInfo(AIndex: Integer): TV2AppearancePresetInfo;
begin
  Result.ID := '';
  Result.Caption := '';
  if (AIndex < 0) or (AIndex >= AppPresetCount) then Exit;
  Result.ID := AppPresets[AIndex].ID;
  Result.Caption := AppPresets[AIndex].Caption;
end;

function AppearancePresetExists(const AName: UTF8String): Boolean;
var
  i: Integer;
begin
  Result := (LowerCase(Trim(string(AName))) = 'custom');
  if Result then Exit;
  for i := 0 to AppPresetCount - 1 do
    if LowerCase(Trim(string(AName))) = string(AppPresets[i].ID) then
      Exit(True);
end;

constructor TV2Appearance.Create;
begin
  inherited Create;
  ResetPreset('ink-dark');
end;

procedure TV2Appearance.ResetPreset(const AName: UTF8String);
var
  i: Integer;
  k: string;
  rec: TAppPresetRec;
begin
  k := LowerCase(Trim(string(AName)));
  rec := AppPresets[0];
  for i := 0 to AppPresetCount - 1 do
    if k = string(AppPresets[i].ID) then
    begin
      rec := AppPresets[i];
      Break;
    end;
  if k = 'custom' then
  begin
    Skin := 'custom';
    if Bg = '' then Bg := AppPresets[0].Bg;
    Exit;
  end;
  if (rec.ID = '') then rec := AppPresets[0];
  Skin := rec.ID;
  Bg := rec.Bg;
  Surface := rec.Surface;
  Card := rec.Card;
  Accent := rec.Accent;
  AccentText := rec.AccentText;
  TextColor := rec.TextColor;
  Muted := rec.Muted;
  Border := rec.Border;
  ButtonBg := rec.ButtonBg;
  ButtonText := rec.ButtonText;
  BackgroundImage := '';
  BackgroundDim := 0;
  ButtonScale := 100;
  MinButtonHeight := 48;
  ChoiceColumns := 1;
  TaskPanelSide := 'right';
end;

procedure TV2Appearance.Assign(Source: TV2Appearance);
begin
  if Source = nil then Exit;
  Skin := Source.Skin;
  Bg := Source.Bg;
  Surface := Source.Surface;
  Card := Source.Card;
  Accent := Source.Accent;
  AccentText := Source.AccentText;
  TextColor := Source.TextColor;
  Muted := Source.Muted;
  Border := Source.Border;
  ButtonBg := Source.ButtonBg;
  ButtonText := Source.ButtonText;
  BackgroundImage := Source.BackgroundImage;
  BackgroundDim := Source.BackgroundDim;
  ButtonScale := Source.ButtonScale;
  MinButtonHeight := Source.MinButtonHeight;
  ChoiceColumns := Source.ChoiceColumns;
  TaskPanelSide := Source.TaskPanelSide;
end;

function TV2Appearance.IsDefault: Boolean;
begin
  Result := (LowerCase(Trim(string(Skin))) = 'ink-dark') and
    (Trim(string(BackgroundImage)) = '') and
    (BackgroundDim = 0) and (ButtonScale = 100) and (MinButtonHeight = 48) and (ChoiceColumns = 1) and
    (LowerCase(Trim(string(Bg))) = '#080706') and
    (LowerCase(Trim(string(Card))) = '#1e1a15') and
    (LowerCase(Trim(string(Accent))) = '#f59e0b') and
    (LowerCase(Trim(string(TaskPanelSide))) = 'right');
end;

procedure AppearanceToJsonObject(A: TV2Appearance; O: TJSONObject);
var
  po: TJSONObject;
begin
  if (A = nil) or (O = nil) then Exit;
  O.Add('skin', TJSONString.Create(A.Skin));
  po := TJSONObject.Create;
  po.Add('bg', TJSONString.Create(A.Bg));
  po.Add('surface', TJSONString.Create(A.Surface));
  po.Add('card', TJSONString.Create(A.Card));
  po.Add('accent', TJSONString.Create(A.Accent));
  po.Add('accentText', TJSONString.Create(A.AccentText));
  po.Add('text', TJSONString.Create(A.TextColor));
  po.Add('muted', TJSONString.Create(A.Muted));
  po.Add('border', TJSONString.Create(A.Border));
  po.Add('button', TJSONString.Create(A.ButtonBg));
  po.Add('buttonText', TJSONString.Create(A.ButtonText));
  O.Add('palette', po);
  if Trim(string(A.BackgroundImage)) <> '' then
    O.Add('backgroundImage', TJSONString.Create(A.BackgroundImage));
  O.Add('backgroundDim', A.BackgroundDim);
  O.Add('buttonScale', A.ButtonScale);
  O.Add('minButtonHeight', A.MinButtonHeight);
  O.Add('choiceColumns', A.ChoiceColumns);
  if Trim(string(A.TaskPanelSide)) = 'left' then
    O.Add('taskPanelSide', TJSONString.Create('left'))
  else
    O.Add('taskPanelSide', TJSONString.Create('right'));
end;

function AppearanceToJson(A: TV2Appearance): TJSONObject;
begin
  Result := TJSONObject.Create;
  AppearanceToJsonObject(A, Result);
end;

procedure AppearanceFromJson(A: TV2Appearance; O: TJSONObject);
var
  po: TJSONObject;
  k: UTF8String;
begin
  if (A = nil) or (O = nil) then Exit;
  k := JsonStr(O, 'skin', 'ink-dark');
  if not AppearancePresetExists(k) then k := 'ink-dark';
  if LowerCase(Trim(string(k))) = 'custom' then
  begin
    A.Skin := 'custom';
  end
  else
    A.ResetPreset(k);
  po := JsonObj(O, 'palette');
  if po <> nil then
  begin
    if IsHexColor(JsonStr(po, 'bg', '')) then A.Bg := JsonStr(po, 'bg', A.Bg);
    if IsHexColor(JsonStr(po, 'surface', '')) then A.Surface := JsonStr(po, 'surface', A.Surface);
    if IsHexColor(JsonStr(po, 'card', '')) then A.Card := JsonStr(po, 'card', A.Card);
    if IsHexColor(JsonStr(po, 'accent', '')) then A.Accent := JsonStr(po, 'accent', A.Accent);
    if IsHexColor(JsonStr(po, 'accentText', '')) then A.AccentText := JsonStr(po, 'accentText', A.AccentText);
    if IsHexColor(JsonStr(po, 'text', '')) then A.TextColor := JsonStr(po, 'text', A.TextColor);
    if IsHexColor(JsonStr(po, 'muted', '')) then A.Muted := JsonStr(po, 'muted', A.Muted);
    if IsHexColor(JsonStr(po, 'border', '')) then A.Border := JsonStr(po, 'border', A.Border);
    if IsHexColor(JsonStr(po, 'button', '')) then A.ButtonBg := JsonStr(po, 'button', A.ButtonBg);
    if IsHexColor(JsonStr(po, 'buttonText', '')) then A.ButtonText := JsonStr(po, 'buttonText', A.ButtonText);
  end;
  A.BackgroundImage := JsonStr(O, 'backgroundImage', '');
  A.BackgroundDim := EnsureRange(Integer(JsonInt(O, 'backgroundDim', 0)), 0, 90);
  A.ButtonScale := EnsureRange(Integer(JsonInt(O, 'buttonScale', 100)), 70, 100);
  A.MinButtonHeight := EnsureRange(Integer(JsonInt(O, 'minButtonHeight', 48)), 44, 72);
  A.ChoiceColumns := EnsureRange(Integer(JsonInt(O, 'choiceColumns', 1)), 1, 3);
  if SameText(Trim(string(JsonStr(O, 'taskPanelSide', 'right'))), 'left') then
    A.TaskPanelSide := 'left'
  else
    A.TaskPanelSide := 'right';
end;

procedure MenuItemToJson(It: TV2MenuItem; O: TJSONObject);
begin
  if It.ID <> '' then O.Add('id', TJSONString.Create(It.ID));
  O.Add('text', TJSONString.Create(It.Text));
  if It.Detail <> '' then O.Add('detail', TJSONString.Create(It.Detail));
  if It.Icon <> '' then O.Add('icon', TJSONString.Create(It.Icon));
  O.Add('action', TJSONString.Create(It.Action));
  if It.Callback <> '' then O.Add('callback', TJSONString.Create(It.Callback));
  if It.Value <> '' then O.Add('value', TJSONString.Create(It.Value));
  if It.Jump <> '' then O.Add('jump', TJSONString.Create(It.Jump));
  if It.MenuID <> '' then O.Add('menu', TJSONString.Create(It.MenuID));
  if It.BattleID <> '' then O.Add('battle', TJSONString.Create(It.BattleID));
  if It.Sound <> '' then O.Add('sound', TJSONString.Create(It.Sound));
  if It.Disabled then O.Add('disabled', True);
end;

procedure MenuItemFromJson(It: TV2MenuItem; O: TJSONObject);
begin
  It.ID := JsonStr(O, 'id', '');
  It.Text := JsonStr(O, 'text', '');
  It.Detail := JsonStr(O, 'detail', '');
  It.Icon := JsonStr(O, 'icon', '');
  It.Action := JsonStr(O, 'action', 'callback');
  It.Callback := JsonStr(O, 'callback', '');
  It.Value := JsonStr(O, 'value', '');
  It.Jump := JsonStr(O, 'jump', '');
  It.MenuID := JsonStr(O, 'menu', '');
  It.BattleID := JsonStr(O, 'battle', '');
  It.Sound := JsonStr(O, 'sound', '');
  It.Disabled := JsonBool(O, 'disabled', False);
end;

procedure MenuToJson(M: TV2MenuDef; O: TJSONObject);
var
  arr: TJSONArray;
  io: TJSONObject;
  i: Integer;
begin
  O.Add('id', TJSONString.Create(M.ID));
  O.Add('title', TJSONString.Create(M.Title));
  if M.Subtitle <> '' then O.Add('subtitle', TJSONString.Create(M.Subtitle));
  if M.DefaultID <> '' then O.Add('defaultId', TJSONString.Create(M.DefaultID));
  if M.TimeoutSeconds > 0 then O.Add('timeoutSeconds', M.TimeoutSeconds);
  if M.Compact then O.Add('compact', True);
  if (M.DisplayMode <> '') and (M.DisplayMode <> 'half') then O.Add('displayMode', TJSONString.Create(M.DisplayMode));
  if M.QuestionImage <> '' then O.Add('questionImage', TJSONString.Create(M.QuestionImage));
  if M.QuestionVideo <> '' then O.Add('questionVideo', TJSONString.Create(M.QuestionVideo));
  if M.QuestionSound <> '' then O.Add('questionSound', TJSONString.Create(M.QuestionSound));
  if M.Accent <> '' then O.Add('accent', TJSONString.Create(M.Accent));
  arr := TJSONArray.Create;
  for i := 0 to M.Items.Count - 1 do
  begin
    io := TJSONObject.Create;
    MenuItemToJson(TV2MenuItem(M.Items[i]), io);
    arr.Add(io);
  end;
  O.Add('items', arr);
end;

procedure MenuFromJson(M: TV2MenuDef; O: TJSONObject);
var
  arr: TJSONArray;
  i: Integer;
  it: TV2MenuItem;
begin
  M.ID := JsonStr(O, 'id', '');
  M.Title := JsonStr(O, 'title', '');
  M.Subtitle := JsonStr(O, 'subtitle', '');
  M.DefaultID := JsonStr(O, 'defaultId', '');
  M.TimeoutSeconds := Integer(JsonInt(O, 'timeoutSeconds', 0));
  M.Compact := JsonBool(O, 'compact', False);
  M.DisplayMode := LowerCase(Trim(string(JsonStr(O, 'displayMode', 'half'))));
  if (M.DisplayMode <> 'full') and (M.DisplayMode <> 'half') then M.DisplayMode := 'half';
  M.QuestionImage := JsonStr(O, 'questionImage', '');
  M.QuestionVideo := JsonStr(O, 'questionVideo', '');
  M.QuestionSound := JsonStr(O, 'questionSound', '');
  M.Accent := JsonStr(O, 'accent', '');
  while M.Items.Count > 0 do
  begin
    TV2MenuItem(M.Items[0]).Free;
    M.Items.Delete(0);
  end;
  arr := JsonArr(O, 'items');
  if arr <> nil then
    for i := 0 to arr.Count - 1 do
      if arr.Items[i].JSONType = jtObject then
      begin
        it := M.AddItem;
        MenuItemFromJson(it, TJSONObject(arr.Items[i]));
      end;
end;

procedure BattleSideToJson(S: TV2BattleSide; O: TJSONObject);
begin
  O.Add('name', TJSONString.Create(S.Name));
  if S.Title <> '' then O.Add('title', TJSONString.Create(S.Title));
  if S.Icon <> '' then O.Add('icon', TJSONString.Create(S.Icon));
  O.Add('hp', S.HP);
  O.Add('atk', S.Atk);
  O.Add('def', S.Def);
  O.Add('qi', S.Qi);
  O.Add('speed', S.Speed);
  O.Add('crit', S.Crit);
end;

procedure BattleSideFromJson(S: TV2BattleSide; O: TJSONObject);
begin
  if O = nil then Exit;
  S.Name := JsonStr(O, 'name', S.Name);
  S.Title := JsonStr(O, 'title', '');
  S.Icon := JsonStr(O, 'icon', '');
  S.HP := Integer(JsonInt(O, 'hp', S.HP));
  S.Atk := Integer(JsonInt(O, 'atk', S.Atk));
  S.Def := Integer(JsonInt(O, 'def', S.Def));
  S.Qi := Integer(JsonInt(O, 'qi', S.Qi));
  S.Speed := Integer(JsonInt(O, 'speed', S.Speed));
  S.Crit := Integer(JsonInt(O, 'crit', S.Crit));
end;

procedure BattleToJson(B: TV2BattleDef; O: TJSONObject);
var
  so, texts: TJSONObject;
begin
  O.Add('id', TJSONString.Create(B.ID));
  O.Add('title', TJSONString.Create(B.Title));
  O.Add('mode', TJSONString.Create(B.Mode));
  if B.Description <> '' then O.Add('description', TJSONString.Create(B.Description));
  if B.Intro <> '' then O.Add('intro', TJSONString.Create(B.Intro));
  O.Add('seed', B.Seed);
  O.Add('maxRounds', B.MaxRounds);
  O.Add('allowFlee', B.AllowFlee);
  if B.DefaultAction <> '' then O.Add('defaultAction', TJSONString.Create(B.DefaultAction));
  if B.TurnSeconds > 0 then O.Add('turnSeconds', B.TurnSeconds);
  if B.TotalSeconds > 0 then O.Add('totalSeconds', B.TotalSeconds);
  if B.WinCallback <> '' then O.Add('winCallback', TJSONString.Create(B.WinCallback));
  if B.LoseCallback <> '' then O.Add('loseCallback', TJSONString.Create(B.LoseCallback));
  if B.FleeCallback <> '' then O.Add('fleeCallback', TJSONString.Create(B.FleeCallback));
  texts := TJSONObject.Create;
  if B.WinText <> '' then texts.Add('win', TJSONString.Create(B.WinText));
  if B.LoseText <> '' then texts.Add('lose', TJSONString.Create(B.LoseText));
  if B.FleeText <> '' then texts.Add('flee', TJSONString.Create(B.FleeText));
  O.Add('texts', texts);
  if B.Accent <> '' then O.Add('accent', TJSONString.Create(B.Accent));
  so := TJSONObject.Create;
  BattleSideToJson(B.Player, so);
  O.Add('player', so);
  so := TJSONObject.Create;
  BattleSideToJson(B.Enemy, so);
  O.Add('enemy', so);
end;

procedure BattleFromJson(B: TV2BattleDef; O: TJSONObject);
var
  texts: TJSONObject;
begin
  B.ID := JsonStr(O, 'id', '');
  B.Title := JsonStr(O, 'title', '');
  B.Mode := JsonStr(O, 'mode', 'duel');
  B.Description := JsonStr(O, 'description', '');
  B.Intro := JsonStr(O, 'intro', '');
  B.Seed := Integer(JsonInt(O, 'seed', 20261228));
  B.MaxRounds := Integer(JsonInt(O, 'maxRounds', 30));
  B.AllowFlee := JsonBool(O, 'allowFlee', True);
  B.DefaultAction := JsonStr(O, 'defaultAction', '');
  B.TurnSeconds := Integer(JsonInt(O, 'turnSeconds', 0));
  B.TotalSeconds := Integer(JsonInt(O, 'totalSeconds', 0));
  B.WinCallback := JsonStr(O, 'winCallback', '');
  B.LoseCallback := JsonStr(O, 'loseCallback', '');
  B.FleeCallback := JsonStr(O, 'fleeCallback', '');
  texts := JsonObj(O, 'texts');
  B.WinText := JsonStr(texts, 'win', '');
  B.LoseText := JsonStr(texts, 'lose', '');
  B.FleeText := JsonStr(texts, 'flee', '');
  B.Accent := JsonStr(O, 'accent', '');
  BattleSideFromJson(B.Player, JsonObj(O, 'player'));
  BattleSideFromJson(B.Enemy, JsonObj(O, 'enemy'));
end;

constructor TV2Project.Create;
begin
  inherited Create;
  Title := '';
  StateFilePrefix := '';
  Author := '';
  Web := '';
  ClickHistoryEnabled := False;
  Welcome := TStringList.Create;
  LicenseActivated := False;
  LicenseTitle := '';
  LicenseText := TStringList.Create;
  Audio := TV2AudioConfig.Create;
  Appearance := TV2Appearance.Create;
  Menus := TList.Create;
  Battles := TList.Create;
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
  Audio.Free;
  Appearance.Free;
  while Menus.Count > 0 do
  begin
    TV2MenuDef(Menus[0]).Free;
    Menus.Delete(0);
  end;
  Menus.Free;
  while Battles.Count > 0 do
  begin
    TV2BattleDef(Battles[0]).Free;
    Battles.Delete(0);
  end;
  Battles.Free;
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
    meta.Add('clickHistory', ClickHistoryEnabled);
    if (Appearance <> nil) and (not Appearance.IsDefault) then
      meta.Add('appearance', AppearanceToJson(Appearance));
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

    if (Audio <> nil) and ((Audio.Bgm <> '') or (Audio.Click <> '') or (Audio.Sounds.Count > 0)) then
    begin
      meta := TJSONObject.Create;
      AudioToJson(Audio, meta);
      rootObj.Add('audio', meta);
    end;
    if Menus.Count > 0 then
    begin
      arr := TJSONArray.Create;
      for i := 0 to Menus.Count - 1 do
      begin
        meta := TJSONObject.Create;
        MenuToJson(TV2MenuDef(Menus[i]), meta);
        arr.Add(meta);
      end;
      rootObj.Add('menus', arr);
    end;
    if Battles.Count > 0 then
    begin
      arr := TJSONArray.Create;
      for i := 0 to Battles.Count - 1 do
      begin
        meta := TJSONObject.Create;
        BattleToJson(TV2BattleDef(Battles[i]), meta);
        arr.Add(meta);
      end;
      rootObj.Add('battles', arr);
    end;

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
    ClickHistoryEnabled := JsonBool(meta, 'clickHistory', False);
    Appearance.ResetPreset('ink-dark');
    if JsonObj(meta, 'appearance') <> nil then
      AppearanceFromJson(Appearance, JsonObj(meta, 'appearance'));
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

    Audio.Bgm := '';
    Audio.Click := '';
    Audio.Sounds.Clear;
    if JsonObj(rootObj, 'audio') <> nil then
      AudioFromJson(Audio, JsonObj(rootObj, 'audio'));

    while Menus.Count > 0 do
    begin
      TV2MenuDef(Menus[0]).Free;
      Menus.Delete(0);
    end;
    arr := JsonArr(rootObj, 'menus');
    if arr <> nil then
      for i := 0 to arr.Count - 1 do
        if arr.Items[i].JSONType = jtObject then
        begin
          su := nil;
          MenuFromJson(AddMenu(''), TJSONObject(arr.Items[i]));
        end;

    while Battles.Count > 0 do
    begin
      TV2BattleDef(Battles[0]).Free;
      Battles.Delete(0);
    end;
    arr := JsonArr(rootObj, 'battles');
    if arr <> nil then
      for i := 0 to arr.Count - 1 do
        if arr.Items[i].JSONType = jtObject then
          BattleFromJson(AddBattle(''), TJSONObject(arr.Items[i]));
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
{ ====================== project extras (audio/menus/battles) ============== }

function ExtraKindCode(const Kind: UTF8String): Integer;
var
  k: string;
begin
  k := LowerCase(Trim(string(Kind)));
  if k = 'audio' then Result := 1
  else if k = 'menus' then Result := 2
  else if k = 'battles' then Result := 3
  else if k = 'appearance' then Result := 4
  else Result := 0;
end;

function ValidMenuAction(const A: UTF8String): Boolean;
var
  s: string;
begin
  s := LowerCase(Trim(string(A)));
  Result := (s = '') or (s = 'callback') or (s = 'jump') or (s = 'menu') or
    (s = 'battle') or (s = 'close') or (s = 'sound');
end;

function ValidBattleMode(const M: UTF8String): Boolean;
var
  s: string;
begin
  s := LowerCase(Trim(string(M)));
  Result := (s = '') or (s = 'duel') or (s = 'tactical') or (s = 'quick');
end;

function ParseExtraText(const Text: UTF8String; out j: TJSONData;
  out ErrMsg: string): Boolean;
var
  t: string;
begin
  j := nil;
  ErrMsg := '';
  Result := False;
  t := Trim(string(Text));
  if t = '' then t := 'null';
  try
    j := GetJSON(t);
  except
    on E: Exception do
    begin
      ErrMsg := 'JSON parse error: ' + E.Message;
      j := nil;
      Exit;
    end;
  end;
  if j = nil then
  begin
    ErrMsg := 'JSON parse error: empty result';
    Exit;
  end;
  Result := True;
end;

function ValidateProjectExtrasJsonText(const Kind, Text: UTF8String;
  out ErrMsg: string): Boolean;
var
  j: TJSONData;
  code, i, k: Integer;
  o, io, so: TJSONObject;
  arr, items: TJSONArray;
  ids: TStringList;
  id, act: UTF8String;
  d: TJSONData;
begin
  Result := False;
  ErrMsg := '';
  code := ExtraKindCode(Kind);
  if code = 0 then
  begin
    ErrMsg := 'unknown extras kind: ' + string(Kind);
    Exit;
  end;
  if not ParseExtraText(Text, j, ErrMsg) then Exit;
  ids := TStringList.Create;
  try
    case code of
      1:
        begin
          if j.JSONType = jtNull then
          begin
            Result := True;
            Exit;
          end;
          if j.JSONType <> jtObject then
          begin
            ErrMsg := 'audio must be a JSON object';
            Exit;
          end;
          o := TJSONObject(j);
          d := JsonGet(o, 'bgm');
          if (d <> nil) and (d.JSONType <> jtString) and (d.JSONType <> jtNull) then
          begin
            ErrMsg := 'audio.bgm must be a string';
            Exit;
          end;
          d := JsonGet(o, 'click');
          if (d <> nil) and (d.JSONType <> jtString) and (d.JSONType <> jtNull) then
          begin
            ErrMsg := 'audio.click must be a string';
            Exit;
          end;
          d := JsonGet(o, 'sounds');
          if (d <> nil) and (d.JSONType <> jtNull) then
          begin
            if d.JSONType <> jtObject then
            begin
              ErrMsg := 'audio.sounds must be an object';
              Exit;
            end;
            so := TJSONObject(d);
            for i := 0 to so.Count - 1 do
              if (so.Items[i].JSONType <> jtString) and (so.Items[i].JSONType <> jtNull) then
              begin
                ErrMsg := 'audio.sounds.' + so.Names[i] + ' must be a string';
                Exit;
              end;
          end;
          Result := True;
        end;
      2:
        begin
          if j.JSONType = jtNull then
          begin
            Result := True;
            Exit;
          end;
          if j.JSONType <> jtArray then
          begin
            ErrMsg := 'menus must be a JSON array';
            Exit;
          end;
          arr := TJSONArray(j);
          for i := 0 to arr.Count - 1 do
          begin
            if arr.Items[i].JSONType <> jtObject then
            begin
              ErrMsg := 'menus[' + IntToStr(i) + '] must be an object';
              Exit;
            end;
            o := TJSONObject(arr.Items[i]);
            id := JsonStr(o, 'id', '');
            if Trim(string(id)) = '' then
            begin
              ErrMsg := 'menus[' + IntToStr(i) + '].id is required';
              Exit;
            end;
            if ids.IndexOf(string(id)) >= 0 then
            begin
              ErrMsg := 'duplicate menu id: ' + string(id);
              Exit;
            end;
            ids.Add(string(id));
            act := LowerCase(Trim(string(JsonStr(o, 'displayMode', 'half'))));
            if (act <> 'half') and (act <> 'full') then
            begin
              ErrMsg := 'menu ' + string(id) + ': displayMode must be "half" or "full"';
              Exit;
            end;
            if Trim(string(JsonStr(o, 'accent', ''))) <> '' then
              if not IsHexColor(JsonStr(o, 'accent', '')) then
              begin
                ErrMsg := 'menu ' + string(id) + ': accent must be a hex color like #f59e0b';
                Exit;
              end;
            d := JsonGet(o, 'items');
            if (d <> nil) and (d.JSONType <> jtNull) then
            begin
              if d.JSONType <> jtArray then
              begin
                ErrMsg := 'menu ' + string(id) + ': items must be an array';
                Exit;
              end;
              items := TJSONArray(d);
              if items.Count > 6 then
              begin
                ErrMsg := 'menu ' + string(id) + ': ' + IntToStr(items.Count) +
                  ' items exceeds the limit of 6 (recommended <= 5)';
                Exit;
              end;
              for k := 0 to items.Count - 1 do
              begin
                if items.Items[k].JSONType <> jtObject then
                begin
                  ErrMsg := 'menu ' + string(id) + ': items[' + IntToStr(k) + '] must be an object';
                  Exit;
                end;
                io := TJSONObject(items.Items[k]);
                act := JsonStr(io, 'action', 'callback');
                if not ValidMenuAction(act) then
                begin
                  ErrMsg := 'menu ' + string(id) + ': invalid action "' + string(act) + '"';
                  Exit;
                end;
              end;
            end;
            d := JsonGet(o, 'timeoutSeconds');
            if (d <> nil) and (d.JSONType <> jtNull) then
              if (d.JSONType <> jtNumber) and (d.JSONType <> jtString) then
              begin
                ErrMsg := 'menu ' + string(id) + ': timeoutSeconds must be a number';
                Exit;
              end;
            if JsonInt(o, 'timeoutSeconds', 0) > 0 then
              if Trim(string(JsonStr(o, 'defaultId', ''))) = '' then
              begin
                ErrMsg := 'menu ' + string(id) + ': timeoutSeconds requires defaultId';
                Exit;
              end;
          end;
          Result := True;
        end;
      3:
        begin
          if j.JSONType = jtNull then
          begin
            Result := True;
            Exit;
          end;
          if j.JSONType <> jtArray then
          begin
            ErrMsg := 'battles must be a JSON array';
            Exit;
          end;
          arr := TJSONArray(j);
          for i := 0 to arr.Count - 1 do
          begin
            if arr.Items[i].JSONType <> jtObject then
            begin
              ErrMsg := 'battles[' + IntToStr(i) + '] must be an object';
              Exit;
            end;
            o := TJSONObject(arr.Items[i]);
            id := JsonStr(o, 'id', '');
            if Trim(string(id)) = '' then
            begin
              ErrMsg := 'battles[' + IntToStr(i) + '].id is required';
              Exit;
            end;
            if ids.IndexOf(string(id)) >= 0 then
            begin
              ErrMsg := 'duplicate battle id: ' + string(id);
              Exit;
            end;
            ids.Add(string(id));
            if Trim(string(JsonStr(o, 'accent', ''))) <> '' then
              if not IsHexColor(JsonStr(o, 'accent', '')) then
              begin
                ErrMsg := 'battle ' + string(id) + ': accent must be a hex color like #f59e0b';
                Exit;
              end;
            act := JsonStr(o, 'mode', 'duel');
            if not ValidBattleMode(act) then
            begin
              ErrMsg := 'battle ' + string(id) + ': invalid mode "' + string(act) +
                '" (expected duel/tactical/quick)';
              Exit;
            end;
            d := JsonGet(o, 'player');
            if (d <> nil) and (d.JSONType <> jtNull) and (d.JSONType <> jtObject) then
            begin
              ErrMsg := 'battle ' + string(id) + ': player must be an object';
              Exit;
            end;
            d := JsonGet(o, 'enemy');
            if (d <> nil) and (d.JSONType <> jtNull) and (d.JSONType <> jtObject) then
            begin
              ErrMsg := 'battle ' + string(id) + ': enemy must be an object';
              Exit;
            end;
            d := JsonGet(o, 'defaultAction');
            if (d <> nil) and (d.JSONType <> jtNull) and (d.JSONType <> jtString) then
            begin
              ErrMsg := 'battle ' + string(id) + ': defaultAction must be a string';
              Exit;
            end;
            if (JsonInt(o, 'turnSeconds', 0) < 0) or (JsonInt(o, 'totalSeconds', 0) < 0) then
            begin
              ErrMsg := 'battle ' + string(id) + ': turnSeconds/totalSeconds cannot be negative';
              Exit;
            end;
          end;
          Result := True;
        end;
      4:
        begin
          if j.JSONType = jtNull then
          begin
            Result := True;
            Exit;
          end;
          if j.JSONType <> jtObject then
          begin
            ErrMsg := 'appearance must be a JSON object';
            Exit;
          end;
          o := TJSONObject(j);
          d := JsonGet(o, 'skin');
          if (d <> nil) and (d.JSONType <> jtString) and (d.JSONType <> jtNull) then
          begin
            ErrMsg := 'appearance.skin must be a string';
            Exit;
          end;
          if not AppearancePresetExists(JsonStr(o, 'skin', 'ink-dark')) then
          begin
            ErrMsg := 'appearance.skin unknown preset: ' + string(JsonStr(o, 'skin', ''));
            Exit;
          end;
          d := JsonGet(o, 'palette');
          if (d <> nil) and (d.JSONType <> jtNull) then
          begin
            if d.JSONType <> jtObject then
            begin
              ErrMsg := 'appearance.palette must be an object';
              Exit;
            end;
            so := TJSONObject(d);
            for k := 0 to so.Count - 1 do
            begin
              if (so.Items[k].JSONType <> jtString) then
              begin
                ErrMsg := 'appearance.palette.' + so.Names[k] + ' must be a hex color string';
                Exit;
              end;
              if not IsHexColor(UTF8String(so.Items[k].AsString)) then
              begin
                ErrMsg := 'appearance.palette.' + so.Names[k] + ' is not a valid hex color (' + so.Items[k].AsString + ')';
                Exit;
              end;
            end;
          end;
          if (JsonInt(o, 'backgroundDim', 0) < 0) or (JsonInt(o, 'backgroundDim', 0) > 90) then
          begin
            ErrMsg := 'appearance.backgroundDim must be between 0 and 90';
            Exit;
          end;
          if (JsonInt(o, 'buttonScale', 100) < 70) or (JsonInt(o, 'buttonScale', 100) > 100) then
          begin
            ErrMsg := 'appearance.buttonScale must be between 70 and 100';
            Exit;
          end;
          if (JsonInt(o, 'minButtonHeight', 48) < 44) or (JsonInt(o, 'minButtonHeight', 48) > 72) then
          begin
            ErrMsg := 'appearance.minButtonHeight must be between 44 and 72';
            Exit;
          end;
          if (JsonInt(o, 'choiceColumns', 1) < 1) or (JsonInt(o, 'choiceColumns', 1) > 3) then
          begin
            ErrMsg := 'appearance.choiceColumns must be between 1 and 3';
            Exit;
          end;
          Result := True;
        end;
    end;
  finally
    j.Free;
    ids.Free;
  end;
end;

function ProjectExtrasToJsonText(P: TV2Project; const Kind: UTF8String): string;
var
  obj: TJSONObject;
  arr: TJSONArray;
  i: Integer;
begin
  Result := '';
  if P = nil then Exit;
  case ExtraKindCode(Kind) of
    1:
      begin
        obj := TJSONObject.Create;
        try
          AudioToJson(P.Audio, obj);
          Result := obj.FormatJSON(DefaultFormat, 2);
        finally
          obj.Free;
        end;
      end;
    2:
      begin
        arr := TJSONArray.Create;
        try
          for i := 0 to P.Menus.Count - 1 do
          begin
            obj := TJSONObject.Create;
            MenuToJson(TV2MenuDef(P.Menus[i]), obj);
            arr.Add(obj);
          end;
          Result := arr.FormatJSON(DefaultFormat, 2);
        finally
          arr.Free;
        end;
      end;
    3:
      begin
        arr := TJSONArray.Create;
        try
          for i := 0 to P.Battles.Count - 1 do
          begin
            obj := TJSONObject.Create;
            BattleToJson(TV2BattleDef(P.Battles[i]), obj);
            arr.Add(obj);
          end;
          Result := arr.FormatJSON(DefaultFormat, 2);
        finally
          arr.Free;
        end;
      end;
    4:
      begin
        obj := AppearanceToJson(P.Appearance);
        try
          Result := obj.FormatJSON(DefaultFormat, 2);
        finally
          obj.Free;
        end;
      end;
  else
    Result := '';
  end;
end;

procedure ApplyProjectExtrasFromJsonText(P: TV2Project;
  const Kind, Text: UTF8String; out ErrMsg: string);
var
  j: TJSONData;
  arr: TJSONArray;
  i: Integer;
  newMenus, newBattles: TList;
  m: TV2MenuDef;
  b: TV2BattleDef;
begin
  ErrMsg := '';
  if P = nil then
  begin
    ErrMsg := 'project is nil';
    Exit;
  end;
  if not ValidateProjectExtrasJsonText(Kind, Text, ErrMsg) then Exit;
  if not ParseExtraText(Text, j, ErrMsg) then Exit;
  try
    case ExtraKindCode(Kind) of
      1:
        begin
          P.Audio.Bgm := '';
          P.Audio.Click := '';
          P.Audio.Sounds.Clear;
          if j.JSONType = jtObject then
            AudioFromJson(P.Audio, TJSONObject(j));
        end;
      2:
        begin
          newMenus := TList.Create;
          try
            if j.JSONType = jtArray then
            begin
              arr := TJSONArray(j);
              for i := 0 to arr.Count - 1 do
              begin
                m := TV2MenuDef.Create;
                try
                  MenuFromJson(m, TJSONObject(arr.Items[i]));
                except
                  m.Free;
                  raise;
                end;
                newMenus.Add(m);
              end;
            end;
            while P.Menus.Count > 0 do
            begin
              TV2MenuDef(P.Menus[0]).Free;
              P.Menus.Delete(0);
            end;
            while newMenus.Count > 0 do
            begin
              P.Menus.Add(newMenus[0]);
              newMenus.Delete(0);
            end;
          finally
            while newMenus.Count > 0 do
            begin
              TV2MenuDef(newMenus[0]).Free;
              newMenus.Delete(0);
            end;
            newMenus.Free;
          end;
        end;
      3:
        begin
          newBattles := TList.Create;
          try
            if j.JSONType = jtArray then
            begin
              arr := TJSONArray(j);
              for i := 0 to arr.Count - 1 do
              begin
                b := TV2BattleDef.Create;
                try
                  BattleFromJson(b, TJSONObject(arr.Items[i]));
                except
                  b.Free;
                  raise;
                end;
                newBattles.Add(b);
              end;
            end;
            while P.Battles.Count > 0 do
            begin
              TV2BattleDef(P.Battles[0]).Free;
              P.Battles.Delete(0);
            end;
            while newBattles.Count > 0 do
            begin
              P.Battles.Add(newBattles[0]);
              newBattles.Delete(0);
            end;
          finally
            while newBattles.Count > 0 do
            begin
              TV2BattleDef(newBattles[0]).Free;
              newBattles.Delete(0);
            end;
            newBattles.Free;
          end;
        end;
      4:
        begin
          if j.JSONType = jtObject then
            AppearanceFromJson(P.Appearance, TJSONObject(j))
          else
            P.Appearance.ResetPreset('ink-dark');
        end;
    end;
  except
    on E: Exception do
      ErrMsg := E.Message;
  end;
  j.Free;
end;

end.