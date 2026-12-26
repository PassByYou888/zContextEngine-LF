unit Z.ContextEngine.V2.Legacy;

{ Legacy TextGame project -> v2 project importer.

  Reads the old editor tree (INI-style TSectionTextData node files + .number /
  .task DFE streams + .moduleinfo + Resource/) and emits a v2 TV2Project.
  All text written to v2 is normalized to UTF-8. Legacy files that are valid
  UTF-8 are taken verbatim; otherwise they are converted from GBK (cp936).
}

{$mode delphi}{$H+}

interface

uses
  SysUtils, Classes, Variants,
  lconvencoding,
  Z.Core, Z.DFE, Z.MemoryStream, Z.ListEngine, Z.PascalStrings, Z.UPascalStrings,
  Z.ContextEngine.V2;

type
  TLegacyImportStats = record
    NodeCount: Integer;
    ScriptNodeCount: Integer;
    InteractiveCount: Integer;
    SubNodeCount: Integer;
    TaskCount: Integer;
    TaskScriptCount: Integer;
    NumberCount: Integer;
    NumberScriptCount: Integer;
    ResourceCount: Integer;
    ScriptUnitCount: Integer;
    ConvertedFromGbk: Integer;
    Warnings: TStringList;
  end;

function ImportLegacyProject(const LegacyDir, OutDir: UTF8String; out Stats: TLegacyImportStats): TV2Project;
procedure FreeLegacyStats(var Stats: TLegacyImportStats);

implementation

function IsValidUtf8(const b: RawByteString): Boolean;
var
  i, n, need: Integer;
  c: Byte;
begin
  Result := True;
  i := 1;
  n := Length(b);
  while i <= n do
  begin
    c := Ord(b[i]);
    if c < $80 then
    begin
      Inc(i);
      Continue;
    end;
    if (c and $E0) = $C0 then
    begin
      need := 1;
      if c < $C2 then
        Exit(False);
    end
    else if (c and $F0) = $E0 then
      need := 2
    else if (c and $F8) = $F0 then
      need := 3
    else
      Exit(False);
    if i + need > n then
      Exit(False);
    Inc(i);
    while need > 0 do
    begin
      if (Ord(b[i]) and $C0) <> $80 then
        Exit(False);
      Inc(i);
      Dec(need);
    end;
  end;
end;

function ReadFileBytes(const fn: UTF8String): RawByteString;
var
  fs: TFileStream;
  sz: Int64;
begin
  fs := TFileStream.Create(fn, fmOpenRead or fmShareDenyNone);
  try
    sz := fs.Size;
    SetLength(Result, sz);
    if sz > 0 then
      fs.ReadBuffer(Result[1], sz);
  finally
    fs.Free;
  end;
end;

procedure WriteFileBytes(const fn: UTF8String; const data: RawByteString);
var
  fs: TFileStream;
begin
  fs := TFileStream.Create(fn, fmCreate);
  try
    if Length(data) > 0 then
      fs.WriteBuffer(data[1], Length(data));
  finally
    fs.Free;
  end;
end;

function DecodeLegacyText(const bytes: RawByteString; var converted: Boolean): UTF8String;
var
  data: RawByteString;
  enc: string;
  ok: Boolean;
  s: string;
begin
  converted := False;
  data := bytes;
  if (Length(data) >= 3) and (Ord(data[1]) = $EF) and (Ord(data[2]) = $BB) and (Ord(data[3]) = $BF) then
    Delete(data, 1, 3);
  if (Length(data) = 0) or IsValidUtf8(data) then
  begin
    SetString(Result, PAnsiChar(data), Length(data));
    Exit;
  end;
  // not UTF-8: fall back to GBK (cp936)
  SetString(s, PAnsiChar(data), Length(data));
  enc := ConvertEncodingToUTF8(s, 'cp936', ok);
  converted := ok;
  Result := UTF8String(enc);
end;

type
  TLegacySection = class
  public
    Name: UTF8String;
    Lines: TStringList;
    constructor Create(const AName: UTF8String);
    destructor Destroy; override;
  end;

  TLegacyDoc = class
  public
    Sections: TList; // of TLegacySection (owns)
    constructor Create;
    destructor Destroy; override;
    procedure LoadFile(const fn: UTF8String; var Converted: Boolean);
    function Find(const AName: UTF8String): TLegacySection;
    function GetStr(const Sec, Key: UTF8String; const Def: UTF8String = ''): UTF8String;
    function GetInt(const Sec, Key: UTF8String; Def: Int64): Int64;
    function GetBool(const Sec, Key: UTF8String; Def: Boolean): Boolean;
    procedure GetLines(const Sec: UTF8String; Dest: TStrings);
  end;

constructor TLegacySection.Create(const AName: UTF8String);
begin
  inherited Create;
  Name := AName;
  Lines := TStringList.Create;
end;

destructor TLegacySection.Destroy;
begin
  Lines.Free;
  inherited Destroy;
end;

constructor TLegacyDoc.Create;
begin
  inherited Create;
  Sections := TList.Create;
end;

destructor TLegacyDoc.Destroy;
var
  i: Integer;
begin
  for i := 0 to Sections.Count - 1 do
    TLegacySection(Sections[i]).Free;
  Sections.Free;
  inherited Destroy;
end;

procedure TLegacyDoc.LoadFile(const fn: UTF8String; var Converted: Boolean);
var
  txt: UTF8String;
  L: TStringList;
  i, p: Integer;
  ln, sname: UTF8String;
  cur: TLegacySection;

  procedure FinalizeSection;
  begin
    if cur = nil then
      Exit;
    while (cur.Lines.Count > 0) and (Trim(cur.Lines[0]) = '') do
      cur.Lines.Delete(0);
    while (cur.Lines.Count > 0) and (Trim(cur.Lines[cur.Lines.Count - 1]) = '') do
      cur.Lines.Delete(cur.Lines.Count - 1);
    Sections.Add(cur);
    cur := nil;
  end;

begin
  txt := DecodeLegacyText(ReadFileBytes(fn), Converted);
  L := TStringList.Create;
  try
    L.Text := txt; // handles LF/CRLF/CR
    cur := nil;
    for i := 0 to L.Count - 1 do
    begin
      ln := UTF8String(Trim(L[i]));
      if (Length(ln) >= 2) and (ln[1] = '[') and (ln[Length(ln)] = ']') then
      begin
        FinalizeSection;
        sname := Trim(Copy(ln, 2, Length(ln) - 2));
        cur := TLegacySection.Create(sname);
      end
      else if cur <> nil then
        cur.Lines.Add(UTF8String(ln));
    end;
    FinalizeSection;
  finally
    L.Free;
  end;
  // note: variable parameter Converted assigned by caller wrapper below
end;

function TLegacyDoc.Find(const AName: UTF8String): TLegacySection;
var
  i: Integer;
begin
  for i := 0 to Sections.Count - 1 do
    if SameText(TLegacySection(Sections[i]).Name, AName) then
      Exit(TLegacySection(Sections[i]));
  Result := nil;
end;

function DecodeBase64Bytes(const s: UTF8String): RawByteString;
const
  Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
var
  i, n, bits, val, pad, p: Integer;
  outLen: Integer;
  c: Char;
  b: Byte;
begin
  Result := '';
  n := Length(s);
  bits := 0;
  val := 0;
  outLen := 0;
  pad := 0;
  SetLength(Result, (n * 3) div 4 + 4);
  for i := 1 to n do
  begin
    c := s[i];
    if c = '=' then
    begin
      Inc(pad);
      Continue;
    end;
    if (c = #13) or (c = #10) or (c = ' ') or (c = #9) then
      Continue;
    p := Pos(c, Alphabet);
    if p = 0 then
      Continue;
    b := p - 1;
    val := (val shl 6) or b;
    Inc(bits, 6);
    if bits >= 8 then
    begin
      Dec(bits, 8);
      Inc(outLen);
      Result[outLen] := Chr((val shr bits) and $FF);
      val := val and ((1 shl bits) - 1);
    end;
  end;
  SetLength(Result, outLen);
  if pad > 0 then
    ; // padding already reflected by the bits counter stopping at full bytes
end;

{ Legacy editor wrote long/Unicode string values as "___base64:<base64 of UTF-8>".
  Also, older node files use "Key:Value" lines instead of "Key=Value". }
function DecodeLegacyValue(const raw: UTF8String): UTF8String;
const
  Marker = '___base64:';
var
  b: RawByteString;
begin
  if Copy(raw, 1, Length(Marker)) = Marker then
  begin
    b := DecodeBase64Bytes(Copy(raw, Length(Marker) + 1, Length(raw)));
    SetString(Result, PAnsiChar(b), Length(b));
  end
  else
    Result := raw;
end;

function TLegacyDoc.GetStr(const Sec, Key: UTF8String; const Def: UTF8String): UTF8String;
var
  S: TLegacySection;
  i, p, p2: Integer;
  ln, k: UTF8String;
begin
  S := Find(Sec);
  if S = nil then
    Exit(Def);
  for i := 0 to S.Lines.Count - 1 do
  begin
    ln := UTF8String(S.Lines[i]);
    if ln = '' then
      Continue;
    p := Pos('=', ln);
    p2 := Pos(':', ln);
    if (p > 0) and ((p2 = 0) or (p < p2)) then
      // k=value
    else if p2 > 0 then
      p := p2
    else
      p := 0;
    if p > 0 then
    begin
      k := Trim(Copy(ln, 1, p - 1));
      if SameText(k, Key) then
        Exit(DecodeLegacyValue(Copy(ln, p + 1, Length(ln) - p)));
    end
    else if SameText(ln, Key) then
      Exit('');
  end;
  Result := Def;
end;

function TLegacyDoc.GetInt(const Sec, Key: UTF8String; Def: Int64): Int64;
var
  s: UTF8String;
begin
  s := Trim(GetStr(Sec, Key, ''));
  if s = '' then
    Exit(Def);
  if not TryStrToInt64(string(s), Result) then
    Result := Def;
end;

function TLegacyDoc.GetBool(const Sec, Key: UTF8String; Def: Boolean): Boolean;
var
  s: UTF8String;
begin
  s := LowerCase(Trim(GetStr(Sec, Key, '')));
  if (s = 'true') or (s = '1') then
    Result := True
  else if (s = 'false') or (s = '0') then
    Result := False
  else
    Result := Def;
end;

procedure TLegacyDoc.GetLines(const Sec: UTF8String; Dest: TStrings);
var
  S: TLegacySection;
  i: Integer;
begin
  S := Find(Sec);
  if S = nil then
    Exit;
  for i := 0 to S.Lines.Count - 1 do
    Dest.Add(UTF8String(S.Lines[i]));
end;

{ -------------------------------------------------------------------------- }

type
  TImporter = class
  public
    Stats: TLegacyImportStats;
    constructor Create;
    destructor Destroy; override;
    procedure Warn(const s: UTF8String);
    function ReadNodeFile(const fn, ExpectedCls: UTF8String; IsRoot: Boolean): TV2Node;
    procedure ReadTaskDfe(df: TDFE; T: TV2Task); overload;
    function ReadNumbersDfe(const fn: UTF8String; P: TV2Project): Boolean;
    function ReadTasksDfe(const fn: UTF8String; P: TV2Project): Boolean;
    procedure ReadModuleInfo(const fn: UTF8String; P: TV2Project);
    procedure ReadResources(const LegacyDir, OutDir: UTF8String; P: TV2Project);
    procedure ReadScriptUnits(const LegacyDir: UTF8String; P: TV2Project);
  end;

constructor TImporter.Create;
begin
  inherited Create;
  FillChar(Stats, SizeOf(Stats), 0);
  Stats.Warnings := TStringList.Create;
end;

destructor TImporter.Destroy;
begin
  Stats.Warnings.Free;
  inherited Destroy;
end;

procedure TImporter.Warn(const s: UTF8String);
begin
  Stats.Warnings.Add(s);
end;

function ExtractDirName(const p: UTF8String): UTF8String;
var
  i: Integer;
begin
  Result := p;
  for i := Length(Result) downto 1 do
    if (Result[i] = '\') or (Result[i] = '/') then
    begin
      Result := Copy(Result, 1, i);
      Exit;
    end;
  Result := '';
end;

function FileStem(const p: UTF8String): UTF8String;
var
  d, base: UTF8String;
  i: Integer;
begin
  d := ExtractDirName(p);
  base := Copy(p, Length(d) + 1, Length(p) - Length(d));
  for i := Length(base) downto 1 do
    if base[i] = '.' then
    begin
      Result := Copy(base, 1, i - 1);
      Exit;
    end;
  Result := base;
end;

function JoinPath(const a, b: UTF8String): UTF8String;
begin
  if (Length(a) > 0) and (a[Length(a)] <> '\') and (a[Length(a)] <> '/') then
    Result := a + '\' + b
  else
    Result := a + b;
end;

procedure SortListBytes(L: TStringList);
var
  i, j: Integer;
  t: string;
begin
  for i := 1 to L.Count - 1 do
  begin
    t := L[i];
    j := i - 1;
    while (j >= 0) and (CompareStr(L[j], t) > 0) do
    begin
      L[j + 1] := L[j];
      Dec(j);
    end;
    L[j + 1] := t;
  end;
end;

procedure SplitNodeRef(const line: UTF8String; out idStr, cls: UTF8String);
var
  p: Integer;
begin
  p := Pos(':', line);
  if p = 0 then
    p := Pos('=', line);
  if p = 0 then
  begin
    idStr := Trim(line);
    cls := '';
  end
  else
  begin
    idStr := Trim(Copy(line, 1, p - 1));
    cls := Trim(Copy(line, p + 1, Length(line) - p));
  end;
end;

function TImporter.ReadNodeFile(const fn, ExpectedCls: UTF8String; IsRoot: Boolean): TV2Node;
var
  doc: TLegacyDoc;
  converted: Boolean;
  cls, idStr, jcls, childIdStr, childFile: UTF8String;
  n, child: TV2Node;
  i, cnt, childID: Integer;
  refLine: UTF8String;
  sl: TStringList;
  S: TLegacySection;
begin
  doc := TLegacyDoc.Create;
  try
    doc.LoadFile(fn, converted);
    if converted then
      Inc(Stats.ConvertedFromGbk);
    cls := doc.GetStr('Main', 'Class', ExpectedCls);
    if cls = '' then
      cls := ExpectedCls;
    if (ExpectedCls <> '') and (not SameText(cls, ExpectedCls)) then
      Warn('class mismatch: file expects ' + ExpectedCls + ' but Main.Class=' + cls + ' in ' + fn);

    if not TryStrToInt(string(Trim(doc.GetStr('Main', 'ID', '0'))), childID) then
      childID := 0;
    n := TV2Node.Create(cls, childID);
    Inc(Stats.NodeCount);
    n.Text := doc.GetStr('Main', 'Text', '');
    n.Expanded := doc.GetBool('Editor', 'Expand', True);

    if SameText(cls, 'Root') then
      n.Entry := doc.GetStr('Root', 'EntryInteractiveNode', '')
    else if SameText(cls, 'Interactive') then
    begin
      Inc(Stats.InteractiveCount);
      n.VisibledTitle := doc.GetBool('view', 'VisibledTitle', False);
      doc.GetLines('Text', n.OriginText);
      n.PrintTriggerInfo := doc.GetBool('view', 'PrintTriggerInfo', False);
      n.ActiveOriginTextIndex := Integer(doc.GetInt('view', 'ActiveOriginTextIndex', -1));
      cnt := Integer(doc.GetInt('view', 'TextCount', 0));
      for i := 1 to cnt do
      begin
        sl := TStringList.Create;
        doc.GetLines(UTF8String('text_' + IntToStr(i)), sl);
        n.OriginTextTable.Add(sl);
      end;
    end
    else if SameText(cls, 'InteractiveSub') then
    begin
      Inc(Stats.SubNodeCount);
      n.UsesPopupJump := doc.GetBool('Jump', 'UsesPopupJump', False);
      n.Jump := doc.GetStr('Jump', 'InteractiveSubNode', '');
      n.Visible := doc.GetBool('Visible', 'Visible', True);
      n.Detail := doc.GetStr('Detail', 'Detail', '');
      n.UsedPlanJump := doc.GetBool('PlanJump', 'UsedPlanJump', False);
      doc.GetLines('PlanJumpTable', n.PlanJumpTable);
      n.ActivePlanIndex := Integer(doc.GetInt('PlanJump', 'Index', -1));
      n.NoVisibleTimeCanShowEffect := doc.GetBool('Visible', 'NoVisibleTimeCanShowEffect', False);
      n.LinkTaskProgress := Integer(doc.GetInt('Visible', 'LinkTaskID', -1));
    end
    else if SameText(cls, 'InteractivePopupBack') then
      n.Visible := doc.GetBool('Visible', 'Visible', True)
    else if SameText(cls, 'Introduce') then
      n.IntroduceNode := doc.GetStr('Introduce', 'Path', '')
    else if SameText(cls, 'Container') or SameText(cls, 'Base') or SameText(cls, '!Base') then
      // no extra fields
    else
      Warn('unknown node class "' + cls + '" in ' + fn);

    n.Script.Active := doc.GetBool('ScriptOptions', 'Actived', False);
    n.Script.Style := doc.GetStr('ScriptOptions', 'Style', 'pascal');
    n.Script.UsedSymbolName := doc.GetBool('ScriptOptions', 'UsedSymbolName', False);
    n.Script.SymbolName := doc.GetStr('ScriptOptions', 'SymbolName', '');
    doc.GetLines('Script', n.Script.Code);
    if n.Script.Active or (n.Script.Code.Count > 0) then
      Inc(Stats.ScriptNodeCount);

    // children
    S := doc.Find('Nodes');
    if S <> nil then
      for i := 0 to S.Lines.Count - 1 do
      begin
        refLine := UTF8String(Trim(S.Lines[i]));
        if refLine = '' then
          Continue;
        SplitNodeRef(refLine, idStr, jcls);
        if not TryStrToInt(string(idStr), childID) then
        begin
          Warn('bad child ref "' + refLine + '" in ' + fn);
          Continue;
        end;
        idStr := UTF8String(IntToStr(childID));
        childFile := JoinPath(JoinPath(ExtractDirName(fn), idStr), idStr + '.txt');
        if not FileExists(childFile) then
        begin
          Warn('missing child file ' + childFile);
          Continue;
        end;
        child := ReadNodeFile(childFile, jcls, False);
        n.Children.Add(child);
      end;

    Result := n;
  finally
    doc.Free;
  end;
end;

procedure ReadDfeStrings(df: TDFE; Dest: TStrings);
var
  cs: TCore_StringList;
  i: Integer;
begin
  cs := TCore_StringList.Create;
  try
    df.Reader.ReadStrings(cs);
    for i := 0 to cs.Count - 1 do
      Dest.Add(U8Str(cs[i]));
  finally
    cs.Free;
  end;
end;

procedure TImporter.ReadTaskDfe(df: TDFE; T: TV2Task);
var
  cnt, i: Integer;
  sub: TDFE;
  child: TV2Task;
begin
  T.Cls := U8Str(df.Reader.ReadString);
  cnt := df.Reader.ReadInteger;
  T.ID := df.Reader.ReadInteger;
  T.Visible := df.Reader.ReadBool;
  T.Extracted := df.Reader.ReadBool;
  T.Silence := df.Reader.ReadBool;
  T.Name := U8Str(df.Reader.ReadString);
  T.Flag := U8Str(df.Reader.ReadString);
  T.Text := U8Str(df.Reader.ReadString);
  ReadDfeStrings(df, T.Description);
  T.StateInformation := U8Str(df.Reader.ReadString);
  T.StateOpened := df.Reader.ReadBool;
  T.StateFinished := df.Reader.ReadBool;
  ReadDfeStrings(df, T.Log);
  df.Reader.ReadVariantList(T.UserVariants);
  // editor-only script block (present in .task saves, absent in compiled streams)
  T.Script.Active := df.Reader.ReadBool;
  T.Script.Style := U8Str(df.Reader.ReadString);
  ReadDfeStrings(df, T.Script.Code);
  if SameText(T.Cls, 'ClockTimeBase') then
  begin
    T.EnabledTimer := df.Reader.ReadBool;
    T.TriggerCycle := df.Reader.ReadDouble;
    T.UsedTime := df.Reader.ReadDouble;
  end;
  Inc(Stats.TaskCount);
  if T.Script.Active or (T.Script.Code.Count > 0) then
    Inc(Stats.TaskScriptCount);

  sub := TDFE.Create;
  try
    for i := 0 to cnt - 1 do
    begin
      df.Reader.ReadDataFrame(sub);
      sub.Reader.index := 0;
      child := TV2Task.Create('!Base', 0);
      ReadTaskDfe(sub, child);
      T.Children.Add(child);
      sub.Clear;
    end;
  finally
    sub.Free;
  end;
end;

function TImporter.ReadTasksDfe(const fn: UTF8String; P: TV2Project): Boolean;
var
  ms: TMS64;
  df: TDFE;
  root: TV2Task;
begin
  Result := False;
  if not FileExists(fn) then
    Exit;
  ms := TMS64.Create;
  df := TDFE.Create;
  try
    ms.LoadFromFile(fn);
    ms.Position := 0;
    df.DecodeFrom(ms);
    root := TV2Task.Create('!Base', 0);
    try
      ReadTaskDfe(df, root);
      P.TaskRoot.Free;
      P.TaskRoot := root;
      Result := True;
    except
      root.Free;
      raise;
    end;
  finally
    df.Free;
    ms.Free;
  end;
end;

function TImporter.ReadNumbersDfe(const fn: UTF8String; P: TV2Project): Boolean;
var
  ms: TMS64;
  df: TDFE;
  n: TV2Number;
begin
  Result := False;
  if not FileExists(fn) then
    Exit;
  ms := TMS64.Create;
  df := TDFE.Create;
  try
    ms.LoadFromFile(fn);
    ms.Position := 0;
    df.DecodeFrom(ms);
    P.ClearNumbers;
    while not df.Reader.IsEnd do
    begin
      n := P.AddNumber;
      n.Name := U8Str(df.Reader.ReadString);
      n.SymbolName := U8Str(df.Reader.ReadString);
      n.Description := U8Str(df.Reader.ReadString);
      n.DetailDescription := U8Str(df.Reader.ReadString);
      n.Origin := df.Reader.ReadVariant;
      n.Current := df.Reader.ReadVariant;
      n.Script.Active := df.Reader.ReadBool;
      ReadDfeStrings(df, n.Script.Code);
      n.Script.Style := U8Str(df.Reader.ReadString);
      Inc(Stats.NumberCount);
      if n.Script.Active or (n.Script.Code.Count > 0) then
        Inc(Stats.NumberScriptCount);
    end;
    Result := True;
  finally
    df.Free;
    ms.Free;
  end;
end;

procedure TImporter.ReadModuleInfo(const fn: UTF8String; P: TV2Project);
var
  doc: TLegacyDoc;
  converted: Boolean;
begin
  if not FileExists(fn) then
    Exit;
  doc := TLegacyDoc.Create;
  try
    doc.LoadFile(fn, converted);
    if converted then
      Inc(Stats.ConvertedFromGbk);
    P.Title := doc.GetStr('Game', 'Title', '');
    P.StateFilePrefix := doc.GetStr('Game', 'prefix', '');
    P.Author := doc.GetStr('Game', 'Author', '');
    P.Web := doc.GetStr('Game', 'Web', '');
    doc.GetLines('Welcome', P.Welcome);
    P.LicenseActivated := doc.GetBool('Game', 'ActivtedLicense', False);
    P.LicenseTitle := doc.GetStr('Game', 'LicenseTitle', '');
    doc.GetLines('License', P.LicenseText);
  finally
    doc.Free;
  end;
end;

procedure TImporter.ReadScriptUnits(const LegacyDir: UTF8String; P: TV2Project);
var
  sr: TSearchRec;
  names: TStringList;
  i: Integer;
  fn: UTF8String;
  text: UTF8String;
  converted: Boolean;
  su: TV2ScriptUnit;
begin
  while P.ScriptUnits.Count > 0 do
  begin
    TV2ScriptUnit(P.ScriptUnits[0]).Free;
    P.ScriptUnits.Delete(0);
  end;
  names := TStringList.Create;
  try
    if FindFirst(JoinPath(LegacyDir, '*.pas'), faAnyFile, sr) = 0 then
    begin
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        if (sr.Attr and faDirectory) <> 0 then
          Continue;
        names.Add(UTF8String(sr.Name));
      until FindNext(sr) <> 0;
      FindClose(sr);
    end;
    SortListBytes(names);
    for i := 0 to names.Count - 1 do
    begin
      fn := JoinPath(LegacyDir, UTF8String(names[i]));
      text := DecodeLegacyText(ReadFileBytes(fn), converted);
      if converted then
        Inc(Stats.ConvertedFromGbk);
      su := TV2ScriptUnit.Create;
      su.Name := UTF8String(ChangeFileExt(string(names[i]), ''));
      su.Source.Text := string(text);
      P.ScriptUnits.Add(su);
      Inc(Stats.ScriptUnitCount);
    end;
  finally
    names.Free;
  end;
end;

procedure TImporter.ReadResources(const LegacyDir, OutDir: UTF8String; P: TV2Project);
var
  srcDir, dstDir, src, dst: UTF8String;
  sr: TSearchRec;
  names: TStringList;
  i: Integer;
begin
  P.ResourceNames.Clear;
  srcDir := JoinPath(LegacyDir, 'Resource');
  if not DirectoryExists(srcDir) then
    Exit;
  dstDir := JoinPath(OutDir, 'resources');
  if not DirectoryExists(OutDir) then
    ForceDirectories(OutDir);
  if not DirectoryExists(dstDir) then
    ForceDirectories(dstDir);
  names := TStringList.Create;
  try
    if FindFirst(JoinPath(srcDir, '*.*'), faAnyFile, sr) = 0 then
    begin
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        if (sr.Attr and faDirectory) <> 0 then
          Continue;
        names.Add(UTF8String(sr.Name));
      until FindNext(sr) <> 0;
      FindClose(sr);
    end;
    SortListBytes(names);
    for i := 0 to names.Count - 1 do
    begin
      src := JoinPath(srcDir, UTF8String(names[i]));
      dst := JoinPath(dstDir, UTF8String(names[i]));
      WriteFileBytes(dst, ReadFileBytes(src));
      P.ResourceNames.Add(names[i]);
      Inc(Stats.ResourceCount);
    end;
  finally
    names.Free;
  end;
end;

function FindRootIni(const LegacyDir: UTF8String): UTF8String;
var
  sr: TSearchRec;
  candidates: TStringList;
  i: Integer;
  doc: TLegacyDoc;
  converted: Boolean;
  fn: UTF8String;
begin
  Result := '';
  candidates := TStringList.Create;
  try
    if FindFirst(JoinPath(LegacyDir, '*.ini'), faAnyFile, sr) = 0 then
    begin
      repeat
        if (sr.Attr and faDirectory) = 0 then
          candidates.Add(UTF8String(sr.Name));
      until FindNext(sr) <> 0;
      FindClose(sr);
    end;
    SortListBytes(candidates);
    for i := 0 to candidates.Count - 1 do
    begin
      fn := JoinPath(LegacyDir, UTF8String(candidates[i]));
      doc := TLegacyDoc.Create;
      try
        doc.LoadFile(fn, converted);
        if SameText(doc.GetStr('Main', 'Class', ''), 'Root') then
          Exit(fn);
      finally
        doc.Free;
      end;
    end;
  finally
    candidates.Free;
  end;
end;

function FindSiblingByExt(const StemDir, BaseStem, Ext: UTF8String): UTF8String;
var
  sr: TSearchRec;
  cand: UTF8String;
begin
  Result := JoinPath(StemDir, BaseStem + Ext);
  if FileExists(Result) then
    Exit;
  Result := '';
  if FindFirst(JoinPath(StemDir, '*.' + Copy(Ext, 2, Length(Ext))), faAnyFile, sr) = 0 then
  begin
    repeat
      if (sr.Attr and faDirectory) = 0 then
      begin
        cand := JoinPath(StemDir, UTF8String(sr.Name));
        Result := cand;
        Break;
      end;
    until FindNext(sr) <> 0;
    FindClose(sr);
  end;
end;

function ImportLegacyProject(const LegacyDir, OutDir: UTF8String; out Stats: TLegacyImportStats): TV2Project;
var
  imp: TImporter;
  dir, iniFn, stemDir, baseStem, fn: UTF8String;
  root: TV2Node;
begin
  dir := IncludeTrailingPathDelimiter(UTF8String(LegacyDir));
  iniFn := FindRootIni(dir);
  if iniFn = '' then
    raise Exception.Create('no root .ini with [Main] Class=Root in ' + string(dir));

  imp := TImporter.Create;
  try
    Result := TV2Project.Create;
    try
      stemDir := ExtractDirName(iniFn);
      baseStem := FileStem(iniFn);
      root := imp.ReadNodeFile(iniFn, 'Root', True);
      Result.Root.Free;
      Result.Root := root;

      imp.ReadModuleInfo(FindSiblingByExt(stemDir, baseStem, '.moduleinfo'), Result);

      fn := FindSiblingByExt(stemDir, baseStem, '.number');
      if fn <> '' then
        imp.ReadNumbersDfe(fn, Result)
      else
        imp.Warn('missing .number file');

      fn := FindSiblingByExt(stemDir, baseStem, '.task');
      if fn <> '' then
        imp.ReadTasksDfe(fn, Result)
      else
        imp.Warn('missing .task file');

      imp.ReadResources(dir, OutDir, Result);
      imp.ReadScriptUnits(dir, Result);

      // keep a copy of stats; caller must call FreeLegacyStats
      Stats := imp.Stats;
      Stats.Warnings := TStringList.Create;
      Stats.Warnings.Assign(imp.Stats.Warnings);
    except
      Result.Free;
      Result := nil;
      raise;
    end;
  finally
    imp.Free;
  end;
end;

procedure FreeLegacyStats(var Stats: TLegacyImportStats);
begin
  Stats.Warnings.Free;
  Stats.Warnings := nil;
end;

end.