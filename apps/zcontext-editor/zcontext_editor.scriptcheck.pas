unit zcontext_editor.scriptcheck;

{ 编辑器脚本语法检查：旧剧本片段/旧脚本库先经 Z.PascalScript 重写器转换，
  再交给内置 PascalScript 解析器做静态语法检测；不执行用户代码。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Graphics, SynHighlighterPas;

type
  TZEditorScriptKind = (eskLegacyFragment, eskLegacyLibrary, eskPascalUnit);

{ 返回 True 表示语法检查通过。AReport 为给编辑器显示的中文报告。 }

function CheckPascalScriptSource(const ASource: string; AKind: TZEditorScriptKind;
  const AUnitName: string; AProjectUnits: TStrings; out AReport: string): Boolean;
{ 把解析器英文报告里的定位统一成中文格式，并保留原始错误信息。 }
function LocalizeSyntaxReport(const AReport: string; ALineOffset: Integer = 0): string;
{ 轻量本地检查：未闭合字符串/注释/括号、begin-end 配对、空脚本提示。 }
function LintPascalLocally(const ASource: string; out AReport: string): Boolean;
{ 从报告里提取第一条诊断的源行号（1 基）；无行号返回 0。 }
function FirstDiagnosticLine(const AReport: string): Integer;
{ 按 Lazarus 内置 Delphi 配色方案配置 Object Pascal 语法高亮：
  关键字/修饰符藏青加粗、注释绿色斜体、字符串与数字蓝色、指令青色。 }
procedure ConfigureDelphiPascalHighlighter(AHighlighter: TSynPasSyn);

implementation

uses
  Z.Core, Z.PascalScript.Engine, Z.ContextEngine.ScriptRewriter;

procedure ConfigureDelphiPascalHighlighter(AHighlighter: TSynPasSyn);
begin
  if not Assigned(AHighlighter) then Exit;
  { 与 Lazarus ColorDelphi.xml 的 LangObjectPascal 方案一致。 }
  AHighlighter.KeyAttri.Foreground := clNavy;
  AHighlighter.KeyAttri.Style := [fsBold];
  AHighlighter.ModifierAttri.Foreground := clNavy;
  AHighlighter.ModifierAttri.Style := [fsBold];
  AHighlighter.CommentAttri.Foreground := clGreen;
  AHighlighter.CommentAttri.Style := [fsItalic];
  AHighlighter.StringAttri.Foreground := clBlue;
  AHighlighter.NumberAttri.Foreground := clBlue;
  AHighlighter.DirectiveAttri.Foreground := clTeal;
  AHighlighter.DirectiveAttri.Style := [];
  AHighlighter.AsmAttri.Foreground := clBlack;
  AHighlighter.IdentifierAttri.Foreground := clBlack;
  AHighlighter.IdentifierAttri.Style := [];
  AHighlighter.SymbolAttri.Foreground := clBlack;
  AHighlighter.SymbolAttri.Style := [];
end;

function StartsWithUnit(const ASource: string): Boolean;
var
  s, low: string;
  i: Integer;
begin
  s := ASource;
  if (Length(s) >= 3) and (s[1] = #$EF) and (s[2] = #$BB) and (s[3] = #$BF) then
    Delete(s, 1, 3);
  i := 1;
  while (i <= Length(s)) and (s[i] in [' ', #9, #10, #13]) do Inc(i);
  low := LowerCase(Copy(s, i, 5));
  Result := (low = 'unit ') or (low = 'unit'#9) or (low = 'unit'#10) or (low = 'unit'#13);
end;

function ParseIntAfter(const AReport, AMarker: string; AStart: Integer): Integer;
var
  p, i, n: Integer;
begin
  Result := 0;
  p := Pos(AMarker, LowerCase(Copy(AReport, AStart, Length(AReport))));
  if p <= 0 then Exit;
  p := AStart + p + Length(AMarker) - 1;
  while (p <= Length(AReport)) and (AReport[p] in [' ', #9]) do Inc(p);
  i := p;
  n := 0;
  while (i <= Length(AReport)) and (AReport[i] >= '0') and (AReport[i] <= '9') do
  begin
    n := n * 10 + Ord(AReport[i]) - Ord('0');
    Inc(i);
  end;
  if i > p then
    Result := n;
end;

function FirstDiagnosticLine(const AReport: string): Integer;
var
  p, q, i, n: Integer;
  s: UTF8String;
begin
  Result := ParseIntAfter(AReport, 'line ', 1);
  if Result > 0 then Exit;
  { 本地化报告格式：第 12 行，第 3 列：... / 第 12 行：...
    统一按 UTF-8 字节串定位“行”字，再向前读取紧邻的数字。 }
  s := UTF8String(AReport);
  p := Pos(UTF8String('行'), s);
  if p <= 0 then Exit;
  i := p - 1;
  while (i > 0) and (s[i] = ' ') do Dec(i);
  q := i;
  while (q > 0) and (s[q] >= '0') and (s[q] <= '9') do Dec(q);
  Inc(q);
  n := 0;
  while (q <= i) and (q <= Length(s)) and (s[q] >= '0') and (s[q] <= '9') do
  begin
    n := n * 10 + Ord(s[q]) - Ord('0');
    Inc(q);
  end;
  if n > 0 then Result := n;
end;

function LocalizeSyntaxReport(const AReport: string; ALineOffset: Integer): string;
var
  lines: TStringList;
  i, p, q, lineNo, colNo: Integer;
  s, low, head: string;

  function ReadNumber(var PosIdx: Integer): Integer;
  var
    start: Integer;
  begin
    Result := 0;
    while (PosIdx <= Length(s)) and (s[PosIdx] in [' ', #9]) do Inc(PosIdx);
    start := PosIdx;
    while (PosIdx <= Length(s)) and (s[PosIdx] >= '0') and (s[PosIdx] <= '9') do
    begin
      Result := Result * 10 + Ord(s[PosIdx]) - Ord('0');
      Inc(PosIdx);
    end;
    if PosIdx = start then Result := 0;
  end;

begin
  lines := TStringList.Create;
  try
    lines.Text := AReport;
    for i := 0 to lines.Count - 1 do
    begin
      s := Trim(lines[i]);
      if s = '' then Continue;
      low := LowerCase(s);
      if Copy(low, 1, 5) = 'line ' then
      begin
        p := 6;
        lineNo := ReadNumber(p);
        while (p <= Length(s)) and (s[p] in [' ', #9, ',']) do Inc(p);
        if Copy(LowerCase(Copy(s, p, 4)), 1, 4) = 'col ' then
        begin
          Inc(p, 4);
          colNo := ReadNumber(p);
        end
        else
          colNo := 0;
        if (p <= Length(s)) and (s[p] = ':') then Inc(p);
        head := Trim(Copy(s, p, Length(s)));
        if head = '' then head := '语法错误';
        if lineNo > 0 then
        begin
          lineNo := lineNo - ALineOffset;
          if lineNo < 1 then lineNo := 1;
          if colNo > 0 then
            s := Format('第 %d 行，第 %d 列：%s', [lineNo, colNo, head])
          else
            s := Format('第 %d 行：%s', [lineNo, head]);
        end
        else
          s := '语法错误：' + head;
      end;
      if Pos('(fatal)', s) > 0 then
      begin
        s := StringReplace(s, '(fatal)', '（致命错误）', [rfReplaceAll]);
      end;
      lines[i] := s;
    end;
    Result := Trim(lines.Text);
  finally
    lines.Free;
  end;
end;

function LintPascalLocally(const ASource: string; out AReport: string): Boolean;
var
  i, n, line: Integer;
  s: UTF8String;
  inStr, inLineComment, inBraceComment, inParenComment: Boolean;
  brackets: array of record
    Ch: Char;
    Line: Integer;
  end;
  bDepth: Integer;
  openCurlyLine: Integer;
  beginStack: array of Integer;
  beginDepth: Integer;
  word: string;
  errors: TStringList;
  procedure AddErr(ALine: Integer; const AMsg: string);
  begin
    if errors.Count < 12 then
      errors.Add(Format('第 %d 行：%s', [ALine, AMsg]));
  end;
  function IsIdentChar(c: Char): Boolean;
  begin
    Result := (c = '_') or (c in ['A'..'Z', 'a'..'z', '0'..'9']);
  end;
  procedure FlushWord;
  var
    lw: string;
  begin
    if word = '' then Exit;
    lw := LowerCase(word);
    if lw = 'begin' then
    begin
      if beginDepth >= Length(beginStack) then SetLength(beginStack, beginDepth + 8);
      beginStack[beginDepth] := line;
      Inc(beginDepth);
    end
    else if lw = 'end' then
    begin
      if beginDepth > 0 then
        Dec(beginDepth)
      else
        AddErr(line, '多余的 end（没有对应的 begin）');
    end;
    word := '';
  end;
begin
  Result := True;
  AReport := '';
  s := UTF8String(ASource);
  if (Length(s) >= 3) and (s[1] = #$EF) and (s[2] = #$BB) and (s[3] = #$BF) then
  begin
    Delete(s, 1, 3);
  end;
  errors := TStringList.Create;
  try
    if Trim(string(s)) = '' then
    begin
      AReport := '脚本为空，尚无内容可检查。';
      Result := True;
      Exit;
    end;
    line := 1;
    inStr := False;
    inLineComment := False;
    inBraceComment := False;
    inParenComment := False;
    bDepth := 0;
    SetLength(brackets, 16);
    beginDepth := 0;
    openCurlyLine := 0;
    word := '';
    n := Length(s);
    i := 1;
    while i <= n do
    begin
      if s[i] = #10 then
      begin
        FlushWord;
        Inc(line);
        inLineComment := False;
        Inc(i);
        Continue;
      end;
      if s[i] = #13 then
      begin
        Inc(i);
        Continue;
      end;
      if inLineComment then
      begin
        Inc(i);
        Continue;
      end;
      if inStr then
      begin
        if s[i] = '''' then
        begin
          if (i < n) and (s[i + 1] = '''') then
            Inc(i, 2)
          else
          begin
            inStr := False;
            Inc(i);
          end;
        end
        else
          Inc(i);
        Continue;
      end;
      if inBraceComment then
      begin
        if s[i] = '}' then
        begin
          inBraceComment := False;
          Inc(i);
        end
        else if s[i] = ')' then
        begin
          inBraceComment := False;
          Inc(i);
        end
        else
          Inc(i);
        Continue;
      end;
      if inParenComment then
      begin
        if (s[i] = '*') and (i < n) and (s[i + 1] = ')') then
        begin
          inParenComment := False;
          Inc(i, 2);
        end
        else
          Inc(i);
        Continue;
      end;
      if (s[i] = '/') and (i < n) and (s[i + 1] = '/') then
      begin
        FlushWord;
        inLineComment := True;
        Inc(i, 2);
        Continue;
      end;
      if s[i] = '{' then
      begin
        FlushWord;
        inBraceComment := True;
        openCurlyLine := line;
        Inc(i);
        Continue;
      end;
      if (s[i] = '(') and (i < n) and (s[i + 1] = '*') then
      begin
        FlushWord;
        inParenComment := True;
        Inc(i, 2);
        Continue;
      end;
      if s[i] = '''' then
      begin
        FlushWord;
        inStr := True;
        Inc(i);
        Continue;
      end;
      if s[i] in ['(', '['] then
      begin
        FlushWord;
        if bDepth >= Length(brackets) then SetLength(brackets, bDepth + 16);
        brackets[bDepth].Ch := s[i];
        brackets[bDepth].Line := line;
        Inc(bDepth);
        Inc(i);
        Continue;
      end;
      if s[i] in [')', ']'] then
      begin
        FlushWord;
        if bDepth <= 0 then
          AddErr(line, '多余的右括号 ' + s[i])
        else
        begin
          if (brackets[bDepth - 1].Ch = '(') <> (s[i] = ')') then
            AddErr(line, '括号不匹配：第 ' + IntToStr(brackets[bDepth - 1].Line) +
              ' 行开始的括号与此处不配对')
          else
            Dec(bDepth);
        end;
        Inc(i);
        Continue;
      end;
      if IsIdentChar(s[i]) and (s[i] <> '''') then
      begin
        if (s[i] = '_') or (s[i] in ['A'..'Z', 'a'..'z']) then
          word := word + s[i]
        else if word <> '' then
          word := word + s[i];
        Inc(i);
        Continue;
      end;
      if word <> '' then
        FlushWord;
      Inc(i);
    end;
    FlushWord;
    if inStr then
      AddErr(line, '字符串字面量未闭合（缺少单引号）');
    if inBraceComment then
      AddErr(openCurlyLine, '花括号注释未闭合（缺少 }）');
    if inParenComment then
      AddErr(line, '(* *) 注释未闭合');
    if bDepth > 0 then
      AddErr(brackets[bDepth - 1].Line, '括号未闭合：' + brackets[bDepth - 1].Ch);
    if beginDepth > 0 then
      AddErr(beginStack[beginDepth - 1], 'begin 块未闭合（缺少对应的 end）');
    Result := errors.Count = 0;
    if not Result then
      AReport := Trim(errors.Text);
  finally
    errors.Free;
  end;
end;

function InjectLegacyTypeStubs(const ASource: string): string;
const
  StubTypes: array[0..12] of string = (
    'TContextEngineInteractiveNode',
    'TContextEngineInteractiveSubNode',
    'TContextEngineInteractivePopupBackNode',
    'TContextEngineIntroduceNode',
    'TContextEngineContainerNode',
    'TContextEngineNode',
    'TContextEngineNodeBase',
    'TContextEngineNodeRoot',
    'TTaskBase',
    'TTaskForTimeClock',
    'TNumberModule',
    'THashVariantList',
    'TCore_ListForObj'
  );
var
  lowSrc, stubs, head: string;
  i, p, q, e, insertAt: Integer;
begin
  lowSrc := LowerCase(ASource);
  Result := ASource;
  p := Pos('implementation', lowSrc);
  if p > 0 then
    head := Copy(Result, 1, p - 1)
  else
    head := Result;
  lowSrc := LowerCase(head);
  stubs := '';
  for i := Low(StubTypes) to High(StubTypes) do
    if (Pos(LowerCase(StubTypes[i]) + '=', lowSrc) = 0) and
       (Pos(LowerCase(StubTypes[i]) + ' =', lowSrc) = 0) then
      stubs := stubs + ' ' + StubTypes[i] + '=class end;';
  if stubs = '' then
    Exit(ASource);
  stubs := ' type' + stubs;
  insertAt := 0;
  q := Pos('uses', LowerCase(head));
  if q > 0 then
  begin
    e := q;
    while (e <= Length(Result)) and (Result[e] <> ';') do Inc(e);
    if e <= Length(Result) then insertAt := e + 1;
  end;
  if insertAt = 0 then
  begin
    q := Pos('interface', LowerCase(head));
    if q > 0 then insertAt := q + Length('interface');
  end;
  if insertAt > 0 then
    Insert(stubs, Result, insertAt)
  else
    Result := stubs + ' ' + Result;
end;

function CheckPascalScriptSource(const ASource: string; AKind: TZEditorScriptKind;
  const AUnitName: string; AProjectUnits: TStrings; out AReport: string): Boolean;
var
  src, notes, localReport, engineReport: string;
  units: TStringList;
  e: TZPascalScriptEngine;
  kind: TZEditorScriptKind;
begin
  AReport := '';
  units := TStringList.Create;
  try
    if AProjectUnits <> nil then
      units.Assign(AProjectUnits);

    kind := AKind;
    if (kind = eskLegacyLibrary) and StartsWithUnit(ASource) then
      kind := eskPascalUnit;

    src := ASource;
    case kind of
      eskLegacyFragment:
        src := RewriteLegacyFragment(ASource, AUnitName, units, notes);
      eskLegacyLibrary:
        src := RewriteLegacyLibraryUnit(ASource, units, notes);
      eskPascalUnit:
        src := ASource;
    end;

    src := InjectLegacyTypeStubs(src);
    e := TZPascalScriptEngine.Create;
    try
      Result := e.CheckSyntax(src, engineReport);
    finally
      DisposeObject(e);
    end;

    if not Result then
    begin
      AReport := LocalizeSyntaxReport(engineReport);
      if AReport = '' then
        AReport := '第 1 行：语法检查未通过';
    end
    else if notes <> '' then
      AReport := '语法检查通过（已按旧脚本规则自动转换）。'
    else
      AReport := '语法检查通过。';

    if Result and not LintPascalLocally(ASource, localReport) then
    begin
      Result := False;
      AReport := localReport;
    end;
  except
    on ex: Exception do
    begin
      Result := False;
      AReport := '语法检查异常：' + ex.Message;
    end;
  end;
end;

end.