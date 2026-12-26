program format_probe;

{$mode delphi}{$H+}

uses
  SysUtils, Classes, Variants, Math,
  Z.Core, Z.MemoryStream, Z.ListEngine, Z.DFE, Z.PascalStrings, Z.UPascalStrings,
  Z.ContextEngine.Task, Z.ContextEngine.NM_LIB;

procedure DumpVariant(const prefix: AnsiString; const v: Variant);
var
  s: AnsiString;
begin
  case VarType(v) and varTypeMask of
    varEmpty, varNull: s := 'NULL';
    varBoolean: s := BoolToStr(Boolean(v), True);
    varInteger, varInt64, varLongWord, varWord, varByte, varSmallint, varShortInt:
      s := IntToStr(Integer(v)) + ' (int)' + IntToStr(VarType(v));
    varSingle, varDouble, varCurrency:
      s := FloatToStr(Double(v)) + ' (float)' + IntToStr(VarType(v));
    varString:
      s := '"' + UTF8Encode(VarToStr(v)) + '" (str)' + IntToStr(VarType(v));
  else
    s := VarToStr(v) + ' (?)' + IntToStr(VarType(v));
  end;
  WriteLn(prefix, s);
end;

procedure DumpNumbers(fn: AnsiString);
var
  ms: TMS64;
  df: TDFE;
  total: Integer;
  name, symbol, desc, detail: SystemString;
  ov, cv: Variant;
  act: Boolean;
  codes: TCore_Strings;
  style: SystemString;
begin
  WriteLn('=== NUMBERS: ', fn);
  if not FileExists(fn) then
  begin
    WriteLn('  (missing)');
    Exit;
  end;
  ms := TMS64.Create;
  ms.LoadFromFile(fn);
  ms.Position := 0;
  df := TDFE.Create;
  df.DecodeFrom(ms);
  WriteLn('  df count=', df.Count);
  total := 0;
  while not df.Reader.IsEnd do
  begin
    name := df.Reader.ReadString;
    symbol := df.Reader.ReadString;
    desc := df.Reader.ReadString;
    detail := df.Reader.ReadString;
    ov := df.Reader.ReadVariant;
    cv := df.Reader.ReadVariant;
    act := df.Reader.ReadBool;
    codes := TCore_StringList.Create;
    df.Reader.ReadStrings(codes);
    style := df.Reader.ReadString;
    WriteLn('  [', total, '] name=', UTF8Encode(name), ' symbol=', UTF8Encode(symbol));
    WriteLn('       desc=', UTF8Encode(desc), ' detail=', UTF8Encode(detail));
    DumpVariant('       origin=', ov);
    DumpVariant('       current=', cv);
    WriteLn('       scriptActived=', act, ' style=', style, ' codeLines=', codes.Count);
    codes.Free;
    Inc(total);
  end;
  WriteLn('  total=', total, ' readerEnd=', df.Reader.IsEnd);
  df.Free;
  ms.Free;
end;

procedure DumpTasks(fn: AnsiString);
var
  ms: TMS64;
  df: TDFE;
  taskCount: Integer;

  procedure LoadTask(level: Integer; const d: TDFE);
  var
    clName: SystemString;
    cnt, i, id: Integer;
    visible, extracted, silence, b1, b2: Boolean;
    name, flag, text, stateInfo, style: SystemString;
    ls: TCore_Strings;
    vari: THashVariantList;
    vnames: TCore_Strings;
    k: Integer;
    sub: TDFE;
    enabledTimer, scriptAct: Boolean;
    trig, used: Double;
    code: TCore_Strings;
  begin
    clName := d.Reader.ReadString;
    cnt := d.Reader.ReadInteger;
    id := d.Reader.ReadInteger;
    visible := d.Reader.ReadBool;
    extracted := d.Reader.ReadBool;
    silence := d.Reader.ReadBool;
    name := d.Reader.ReadString;
    flag := d.Reader.ReadString;
    text := d.Reader.ReadString;
    ls := TCore_StringList.Create;
    d.Reader.ReadStrings(ls);
    stateInfo := d.Reader.ReadString;
    b1 := d.Reader.ReadBool;
    b2 := d.Reader.ReadBool;
    ls.Free;
    ls := TCore_StringList.Create;
    d.Reader.ReadStrings(ls);
    vari := THashVariantList.Create;
    d.Reader.ReadVariantList(vari);
    scriptAct := d.Reader.ReadBool;
    style := d.Reader.ReadString;
    code := TCore_StringList.Create;
    d.Reader.ReadStrings(code);
    Inc(taskCount);
    if taskCount <= 12 then
    begin
      WriteLn(StringOfChar(' ', level * 2), 'TASK class=', clName, ' children=', cnt, ' id=', id,
        ' vis=', visible, ' ext=', extracted, ' sil=', silence, ' states=', Ord(b1), Ord(b2));
      WriteLn(StringOfChar(' ', level * 2), '  name=', UTF8Encode(name), ' flag=', UTF8Encode(flag),
        ' text=', UTF8Encode(text), ' descLines=', ls.Count,
        ' scriptAct=', scriptAct, ' style=', style, ' codeLines=', code.Count);
      if vari.Count > 0 then
      begin
        vnames := TCore_StringList.Create;
        vari.GetNameList(vnames);
        for k := 0 to vnames.Count - 1 do
        begin
          Write('  variant[', UTF8Encode(vnames[k]), ']= ');
          DumpVariant('', vari[vnames[k]]);
        end;
        vnames.Free;
      end;
    end;
    if clName = 'ClockTimeBase' then
    begin
      enabledTimer := d.Reader.ReadBool;
      trig := d.Reader.ReadDouble;
      used := d.Reader.ReadDouble;
      if taskCount <= 12 then
        WriteLn(StringOfChar(' ', level * 2), '  clock enabled=', enabledTimer, ' cycle=', trig, ' used=', used);
    end;
    if (not d.Reader.IsEnd) and (taskCount <= 12) then
      WriteLn(StringOfChar(' ', level * 2), '  WARNING trailing entries=', d.Count - d.Reader.index);
    ls.Free;
    vari.Free;
    code.Free;
    sub := TDFE.Create;
    for i := 0 to cnt - 1 do
    begin
      d.Reader.ReadDataFrame(sub);
      sub.Reader.index := 0;
      LoadTask(level + 1, sub);
      sub.Clear;
    end;
    sub.Free;
  end;

begin
  WriteLn('=== TASKS: ', fn);
  if not FileExists(fn) then
  begin
    WriteLn('  (missing)');
    Exit;
  end;
  taskCount := 0;
  ms := TMS64.Create;
  ms.LoadFromFile(fn);
  ms.Position := 0;
  df := TDFE.Create;
  df.DecodeFrom(ms);
  LoadTask(0, df);
  WriteLn('  total tasks=', taskCount);
  df.Free;
  ms.Free;
end;

var
  sr: TSearchRec;
  dir: AnsiString;
begin
  if ParamStr(1) = '' then
  begin
    WriteLn('usage: format_probe <project_dir>');
    Halt(1);
  end;
  dir := IncludeTrailingPathDelimiter(ParamStr(1));
  if FindFirst(dir + '*.number', faAnyFile, sr) = 0 then
  begin
    DumpNumbers(dir + sr.Name);
    FindClose(sr);
  end;
  if FindFirst(dir + '*.task', faAnyFile, sr) = 0 then
  begin
    DumpTasks(dir + sr.Name);
    FindClose(sr);
  end;
end.