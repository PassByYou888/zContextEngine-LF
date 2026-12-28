unit zcontext_editor.intellisense;

{ 脚本编辑器智能提示适配层。
  所有成员补全与函数签名都来自最新 Z.PascalScript.IntelliSense 官方 API，
  编辑器不再维护手写成员表/签名表。这里只做三件事：
    1. 把旧式 TextGame 脚本片段包装成可分析的临时 unit，并注入 Game/Node 等运行期符号；
    2. 将历史写法 Game.InterfaceEngine.*、Game.NM_xxx.*、Game.T_xxx.*、Game.Engine.*
       解析成已知宿主类型，通过临时接收者变量让官方 IntelliSense 给出完整成员；
    3. 把结果转换成编辑器/浮窗可直接使用的轻量结构。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes,
  Z.PascalScript.Native, Z.PascalScript.Engine, Z.PascalScript.IntelliSense,
  Z.ContextEngine.V2, Z.ContextEngine.ScriptHost;

type
  TEditorScriptContext = (escNode, escTask, escNumber, escScriptUnit);

  TEditorCompletionItem = record
    Name: string;
    Detail: string;
    Kind: TZPSMemberKind;
  end;

  TEditorCompletionResult = class
  public
    ReceiverExpr: string;
    ReceiverType: string;
    Prefix: string;
    Diagnostic: string;
    Items: array of TEditorCompletionItem;
    destructor Destroy; override;
    procedure Add(const AName, ADetail: string; AKind: TZPSMemberKind = zmkUnknown);
    function IndexOfName(const AName: string): Integer;
    procedure SortByName;
  end;

  TEditorSignature = record
    Available: Boolean;
    Title: string;
    Name: string;
    CallName: string;
    ReturnType: string;
    SignatureText: string;
    Params: array of string;
    ActiveParam: Integer;
    ActiveIndex: Integer;
    OverloadCount: Integer;
  end;

  { 声明定位结果。Line/Column 已换算回编辑器原始脚本坐标；
    Jumpable=False 表示声明来自注入头部或宿主类，仅可展示。 }
  TEditorDeclaration = record
    Found: Boolean;
    Jumpable: Boolean;
    Identifier: string;
    QualifiedName: string;
    KindName: string;
    Signature: string;
    TypeName: string;
    ReturnType: string;
    UnitName: string;
    DeclaringType: string;
    Diagnostic: string;
    Line: Integer;
    Column: Integer;
    MatchCount: Integer;
    IsLocal: Boolean;
    IsInherited: Boolean;
    IsStatic: Boolean;
    IsClassMember: Boolean;
    IsOverload: Boolean;
  end;

  TEditorSymbolItem = record
    Name: string;
    QualifiedName: string;
    KindName: string;
    Signature: string;
    UnitName: string;
    DeclaringType: string;
    Line: Integer;
    Column: Integer;
    Jumpable: Boolean;
    IsLocal: Boolean;
    IsInherited: Boolean;
    IsStatic: Boolean;
    IsClassMember: Boolean;
    IsOverload: Boolean;
  end;

  TEditorSymbolSearchResult = class
  public
    Query: string;
    TotalMatches: Integer;
    Truncated: Boolean;
    Diagnostic: string;
    Items: array of TEditorSymbolItem;
    destructor Destroy; override;
  end;

  TEditorIntelliSense = class
  private
    FEngine: TZPascalScriptEngine;
    FProject: TV2Project;
    FContext: TEditorScriptContext;
    FNodeClass: string;
    procedure EnsureEngine;
    function NodeTypeName(const ACls: string): string;
    function EffectiveNodeTypeName: string;
    function BuildAnalysisSource(const ASrc: string; out ALineDelta: Integer;
      out AHeaderLine: Integer): string;
    function ProjectReceiverType(const AReceiver: string): string;
    function TryReplaceReceiver(var ASource: string; var ACaretPos: Integer;
      ACaretByteCol, ARecvStartByte, ARecvLen: Integer;
      const ATypeName: string): Boolean;
    function ProjectSymbolCompletion(const AReceiver: string): TEditorCompletionResult;
    procedure FillSignature(const ASig: TZPSSignatureHelp; var AResult: TEditorSignature);
  public
    constructor Create;
    destructor Destroy; override;
    procedure SetProject(AProject: TV2Project);
    procedure SetContext(AContext: TEditorScriptContext; const ANodeClass: string);
    function QueryMember(const ASrc: string; const ALineText: string;
      AEditorLine, AEditorCharCol: Integer): TEditorCompletionResult;
    function QuerySignature(const ASrc: string;
      AEditorLine, AEditorCharCol: Integer; out AResult: TEditorSignature): Boolean;
    function QueryDeclaration(const ASrc: string;
      AEditorLine, AEditorCharCol: Integer): TEditorDeclaration;
    function QuerySymbols(const ASrc, AQuery: string;
      AMaxResults: Integer = 200): TEditorSymbolSearchResult;
  end;

function EditorNormalizeLF(const S: string): string;
function EditorLineHasMemberDot(const ALineText: string; ACharCol: Integer): Boolean;
function EditorLineCharBeforeCaret(const ALineText: string; ACharCol: Integer): Char;
function EditorWordAt(const ALineText: string; ACharCol: Integer): string;

implementation

function EditorNormalizeLF(const S: string): string;
var
  i: Integer;
  c: Char;
begin
  Result := '';
  i := 1;
  while i <= Length(S) do
  begin
    c := S[i];
    if c = #13 then
    begin
      Result := Result + #10;
      if (i < Length(S)) and (S[i + 1] = #10) then Inc(i);
    end
    else
      Result := Result + c;
    Inc(i);
  end;
  if (Length(Result) >= 3) and (Result[1] = #$EF) and (Result[2] = #$BB) and (Result[3] = #$BF) then
    Delete(Result, 1, 3);
end;

function IsIdentByte(C: Char): Boolean;
begin
  Result := (C = '_') or (C in ['A'..'Z', 'a'..'z', '0'..'9']);
end;

function LowerAscii(const S: string): string;
var
  i: Integer;
begin
  Result := S;
  for i := 1 to Length(Result) do
    if Result[i] in ['A'..'Z'] then
      Result[i] := Chr(Ord(Result[i]) + 32);
end;

function IsWordChar(C: Char): Boolean;
begin
  Result := (C = '_') or (C in ['A'..'Z', 'a'..'z', '0'..'9']);
end;

function CharColToByteCol(const ALine: string; ACharCol: Integer): Integer;
var
  i, chars, step: Integer;
  b: Byte;
begin
  if ACharCol <= 1 then Exit(1);
  i := 0;       { 0-based byte index }
  chars := 1;   { 当前列号 }
  while (i < Length(ALine)) and (chars < ACharCol) do
  begin
    b := Ord(ALine[i + 1]);
    if (b and $80) = 0 then step := 1
    else if (b and $E0) = $C0 then step := 2
    else if (b and $F0) = $E0 then step := 3
    else if (b and $F8) = $F0 then step := 4
    else step := 1;
    Inc(i, step);
    Inc(chars);
  end;
  Result := i + 1; { 1-based byte column }
end;

function ByteColToCharCol(const ALine: string; AByteCol: Integer): Integer;
var
  i, chars, step, target: Integer;
  b: Byte;
begin
  if AByteCol <= 1 then Exit(1);
  target := AByteCol;
  i := 0;
  chars := 1;
  while (i < Length(ALine)) and (i + 1 < target) do
  begin
    b := Ord(ALine[i + 1]);
    if (b and $80) = 0 then step := 1
    else if (b and $E0) = $C0 then step := 2
    else if (b and $F0) = $E0 then step := 3
    else if (b and $F8) = $F0 then step := 4
    else step := 1;
    Inc(i, step);
    if i + 1 > target then Break;
    Inc(chars);
  end;
  Result := chars;
end;

function EditorWordAt(const ALineText: string; ACharCol: Integer): string;
var
  s: string;
  i, j, n: Integer;
begin
  Result := '';
  s := ALineText;
  n := Length(s);
  if n = 0 then Exit;
  if ACharCol < 1 then ACharCol := 1;
  i := ACharCol;
  if i > n then i := n;
  if (i > 1) and (not IsWordChar(s[i])) and IsWordChar(s[i - 1]) then Dec(i);
  if not IsWordChar(s[i]) then Exit;
  j := i;
  while (j > 1) and IsWordChar(s[j - 1]) do Dec(j);
  while (i <= n) and IsWordChar(s[i]) do Inc(i);
  Result := Copy(s, j, i - j);
end;

function EditorLineHasMemberDot(const ALineText: string; ACharCol: Integer): Boolean;
var
  byteCol: Integer;
begin
  { 只有光标紧跟在成员点号后才自动弹出成员补全。
    选中补全项后文本变成 Node.Member，虽然行内仍有点号，但光标不在点号后；
    若此时再次触发补全，会在下一次输入“.”时造成补全状态重入/报错。 }
  byteCol := CharColToByteCol(ALineText, ACharCol);
  Result := (byteCol >= 2) and (byteCol - 1 <= Length(ALineText)) and
    (ALineText[byteCol - 1] = '.');
end;

function EditorLineCharBeforeCaret(const ALineText: string; ACharCol: Integer): Char;
var
  byteCol: Integer;
begin
  Result := #0;
  byteCol := CharColToByteCol(ALineText, ACharCol);
  if (byteCol >= 2) and (byteCol - 1 <= Length(ALineText)) then
    Result := ALineText[byteCol - 1];
end;

function GetSourceLine(const S: string; ALine: Integer; out AStart: Integer): string;
var
  i, line, startPos, endPos: Integer;
begin
  Result := '';
  AStart := 1;
  if ALine < 1 then ALine := 1;
  line := 1;
  startPos := 1;
  i := 1;
  while (i <= Length(S)) and (line < ALine) do
  begin
    if S[i] = #10 then
    begin
      Inc(line);
      startPos := i + 1;
    end;
    Inc(i);
  end;
  AStart := startPos;
  if line < ALine then Exit;
  endPos := startPos;
  while (endPos <= Length(S)) and (S[endPos] <> #10) do
    Inc(endPos);
  Result := Copy(S, startPos, endPos - startPos);
end;

function LineStartBytePos(const S: string; ALine: Integer): Integer;
var
  i, line: Integer;
begin
  if ALine < 1 then ALine := 1;
  Result := 1;
  line := 1;
  i := 1;
  while (i <= Length(S)) and (line < ALine) do
  begin
    if S[i] = #10 then
    begin
      Inc(line);
      Result := i + 1;
    end;
    Inc(i);
  end;
end;

function PosAtLineColByte(const S: string; ALine, AByteCol: Integer): Integer;
var
  lineStart, lineEnd: Integer;
begin
  if ALine < 1 then ALine := 1;
  if AByteCol < 1 then AByteCol := 1;
  lineStart := LineStartBytePos(S, ALine);
  lineEnd := lineStart;
  while (lineEnd <= Length(S)) and (S[lineEnd] <> #10) do
    Inc(lineEnd);
  if lineStart > Length(S) then Exit(Length(S) + 1);
  if lineStart + AByteCol - 1 > lineEnd then
    Result := lineEnd
  else
    Result := lineStart + AByteCol - 1;
end;

function SourceDeclaresName(const ASrc, AName: string): Boolean;
var
  i, j, n: Integer;
  word: string;
  c: Char;
begin
  Result := False;
  n := Length(AName);
  i := 1;
  while i <= Length(ASrc) do
  begin
    c := ASrc[i];
    if not IsWordChar(c) then
    begin
      Inc(i);
      Continue;
    end;
    j := i;
    while (j <= Length(ASrc)) and IsWordChar(ASrc[j]) do Inc(j);
    word := Copy(ASrc, i, j - i);
    if SameText(word, AName) then
    begin
      { 只把 `Name:`（排除 `Name :=` 赋值）或 `Name,` 当作声明。 }
      while (j <= Length(ASrc)) and (ASrc[j] in [' ', #9, #10, #13]) do Inc(j);
      if (j <= Length(ASrc)) and (ASrc[j] = ':') then
      begin
        Inc(j);
        while (j <= Length(ASrc)) and (ASrc[j] in [' ', #9]) do Inc(j);
        if (j > Length(ASrc)) or (ASrc[j] <> '=') then
          Exit(True);
      end
      else if (j <= Length(ASrc)) and (ASrc[j] = ',') then
        Exit(True);
    end;
    i := j;
  end;
end;

function StartsWithUnit(const ASrc: string): Boolean;
var
  p: Integer;
  low: string;
begin
  p := 1;
  while (p <= Length(ASrc)) and (ASrc[p] in [' ', #9, #10, #13]) do Inc(p);
  low := LowerAscii(Copy(ASrc, p, 5));
  Result := (low = 'unit ') or (low = 'unit'#10) or (low = 'unit'#9);
end;

{ 粗略跳过注释与字符串，返回从 AStart 起第一个独立关键字的位置（小写比较）。 }
function FindKeywordOutside(const S: string; AStart: Integer; const AWord: string): Integer;
var
  i, j: Integer;
  c: Char;
  w: string;
begin
  Result := 0;
  i := AStart;
  while i <= Length(S) do
  begin
    c := S[i];
    if (c = '''') then
    begin
      Inc(i);
      while (i <= Length(S)) and (S[i] <> '''') do Inc(i);
      Inc(i);
      Continue;
    end;
    if (c = '/') and (i < Length(S)) and (S[i + 1] = '/') then
    begin
      while (i <= Length(S)) and (S[i] <> #10) do Inc(i);
      Continue;
    end;
    if c = '{' then
    begin
      while (i <= Length(S)) and (S[i] <> '}') do Inc(i);
      Inc(i);
      Continue;
    end;
    if (c = '(') and (i < Length(S)) and (S[i + 1] = '*') then
    begin
      Inc(i, 2);
      while (i < Length(S)) and not ((S[i] = '*') and (S[i + 1] = ')')) do Inc(i);
      Inc(i, 2);
      Continue;
    end;
    if IsWordChar(c) then
    begin
      j := i;
      while (j <= Length(S)) and IsWordChar(S[j]) do Inc(j);
      w := LowerAscii(Copy(S, i, j - i));
      if w = AWord then Exit(i);
      i := j;
      Continue;
    end;
    Inc(i);
  end;
end;

function FindCharOutside(const S: string; AStart: Integer; AChar: Char;
  out APos: Integer): Boolean;
var
  i: Integer;
  c: Char;
begin
  Result := False;
  APos := 0;
  i := AStart;
  while i <= Length(S) do
  begin
    c := S[i];
    if c = '''' then
    begin
      Inc(i);
      while (i <= Length(S)) and (S[i] <> '''') do Inc(i);
      Inc(i);
      Continue;
    end;
    if (c = '/') and (i < Length(S)) and (S[i + 1] = '/') then
    begin
      while (i <= Length(S)) and (S[i] <> #10) do Inc(i);
      Continue;
    end;
    if c = '{' then
    begin
      while (i <= Length(S)) and (S[i] <> '}') do Inc(i);
      Inc(i);
      Continue;
    end;
    if c = AChar then
    begin
      APos := i;
      Exit(True);
    end;
    Inc(i);
  end;
end;

function InsertDeclsIntoUnit(const Src: string): string;
var
  pInterface, pImpl, pUses, pSemi: Integer;
  DeclStr: string;
begin
  DeclStr := ' var Game: TContextGameHost; _EdRecv: TObject;';
  pInterface := FindKeywordOutside(Src, 1, 'interface');
  if pInterface <= 0 then Exit(Src);
  pImpl := FindKeywordOutside(Src, pInterface + 9, 'implementation');
  if pImpl <= 0 then pImpl := Length(Src) + 1;
  pUses := FindKeywordOutside(Src, pInterface + 9, 'uses');
  if (pUses > 0) and (pUses < pImpl) and FindCharOutside(Src, pUses + 4, ';', pSemi) then
  begin
    if pSemi < pImpl then
      Result := Copy(Src, 1, pSemi) + DeclStr + Copy(Src, pSemi + 1, MaxInt)
    else
      Result := Copy(Src, 1, pInterface + 8) + DeclStr + Copy(Src, pInterface + 9, MaxInt);
  end
  else
    Result := Copy(Src, 1, pInterface + 8) + DeclStr + Copy(Src, pInterface + 9, MaxInt);
end;

procedure SplitLinesLF(const S: string; ALines: TStrings);
var
  p: Integer;
  rest: string;
begin
  ALines.Clear;
  rest := S;
  while True do
  begin
    p := Pos(#10, rest);
    if p <= 0 then
    begin
      ALines.Add(rest);
      Break;
    end;
    ALines.Add(Copy(rest, 1, p - 1));
    Delete(rest, 1, p);
  end;
end;

function JoinLinesLF(ALines: TStrings): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to ALines.Count - 1 do
  begin
    if i > 0 then Result := Result + #10;
    Result := Result + ALines[i];
  end;
end;

{ ----------------------- TEditorCompletionResult ------------------------ }

destructor TEditorCompletionResult.Destroy;
begin
  inherited Destroy;
end;

function TEditorCompletionResult.IndexOfName(const AName: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(Items) do
    if SameText(Items[i].Name, AName) then Exit(i);
  Result := -1;
end;

procedure TEditorCompletionResult.Add(const AName, ADetail: string;
  AKind: TZPSMemberKind);
var
  n: Integer;
begin
  if Trim(AName) = '' then Exit;
  if IndexOfName(AName) >= 0 then Exit;
  n := Length(Items);
  SetLength(Items, n + 1);
  Items[n].Name := AName;
  Items[n].Detail := ADetail;
  Items[n].Kind := AKind;
end;

procedure TEditorCompletionResult.SortByName;
var
  i, j: Integer;
  tmp: TEditorCompletionItem;
begin
  for i := 1 to High(Items) do
  begin
    tmp := Items[i];
    j := i - 1;
    while (j >= 0) and (CompareText(Items[j].Name, tmp.Name) > 0) do
    begin
      Items[j + 1] := Items[j];
      Dec(j);
    end;
    Items[j + 1] := tmp;
  end;
end;

{ -------------------------- TEditorIntelliSense -------------------------- }

constructor TEditorIntelliSense.Create;
begin
  inherited Create;
  FEngine := nil;
  FProject := nil;
  FContext := escNode;
  FNodeClass := '';
end;

destructor TEditorIntelliSense.Destroy;
begin
  FEngine.Free;
  inherited Destroy;
end;

procedure TEditorIntelliSense.EnsureEngine;
begin
  if FEngine <> nil then Exit;
  FEngine := TZPascalScriptEngine.Create;
  FEngine.RegisterHostModule(@ZPSRegisterContextScriptHost);
end;

procedure TEditorIntelliSense.SetProject(AProject: TV2Project);
begin
  FProject := AProject;
end;

procedure TEditorIntelliSense.SetContext(AContext: TEditorScriptContext;
  const ANodeClass: string);
begin
  FContext := AContext;
  FNodeClass := ANodeClass;
end;

function TEditorIntelliSense.NodeTypeName(const ACls: string): string;
var
  c: string;
begin
  c := LowerAscii(Trim(ACls));
  if c = 'root' then Result := 'TContextEngineNodeRoot'
  else if c = 'interactive' then Result := 'TContextEngineInteractiveNode'
  else if c = 'interactivesub' then Result := 'TContextEngineInteractiveSubNode'
  else if (Pos('popupback', c) > 0) or (Pos('popup_back', c) > 0) then
    Result := 'TContextEngineInteractivePopupBackNode'
  else if (c = 'container') or (c = 'base') then
    Result := 'TContextEngineNode'
  else
    Result := 'TContextEngineNode';
end;

function TEditorIntelliSense.EffectiveNodeTypeName: string;
begin
  if Trim(FNodeClass) <> '' then
    Result := NodeTypeName(FNodeClass)
  else
    Result := 'TContextEngineInteractiveNode';
end;

function FindNodeClassByID(ANode: TV2Node; AID: Integer): string;
var
  i: Integer;
  found: string;
begin
  Result := '';
  if ANode = nil then Exit;
  if ANode.ID = AID then Exit(string(ANode.Cls));
  for i := 0 to ANode.Children.Count - 1 do
  begin
    found := FindNodeClassByID(TV2Node(ANode.Children[i]), AID);
    if found <> '' then Exit(found);
  end;
end;

function FindTaskClassByName(ATask: TV2Task; const AName: string): string;
var
  i: Integer;
  nm, found: string;
begin
  Result := '';
  if ATask = nil then Exit;
  nm := string(ATask.Name);
  if (nm <> '') and SameText(nm, AName) then
    Exit(string(ATask.Cls));
  if (nm <> '') and SameText('T_' + nm, AName) then
    Exit(string(ATask.Cls));
  for i := 0 to ATask.Children.Count - 1 do
  begin
    found := FindTaskClassByName(TV2Task(ATask.Children[i]), AName);
    if found <> '' then Exit(found);
  end;
end;

function TEditorIntelliSense.ProjectReceiverType(const AReceiver: string): string;
var
  low, rest, cls: string;
  id: Integer;
begin
  Result := '';
  low := LowerAscii(Trim(AReceiver));
  if (low = '') then Exit;
  if Copy(low, 1, 5) = 'game.' then
    rest := Copy(low, 6, MaxInt)
  else
    rest := low;

  if (rest = 'interfaceengine') or (rest = 'engine') then
    Exit('TContextInterfaceDataEngine');
  if (rest = 'nm') or SameText(Copy(rest, 1, 3), 'nm_') then
    Exit('TNumberModule');
  if rest = 'task' then
    Exit('TTaskBase');
  if SameText(Copy(rest, 1, 2), 't_') then
  begin
    cls := '';
    if FProject <> nil then
      cls := FindTaskClassByName(FProject.TaskRoot, rest);
    if Pos('CLOCK', UpperCase(cls)) > 0 then
      Exit('TTaskForTimeClock');
    Exit('TTaskBase');
  end;
  if rest = 'node' then
    Exit(EffectiveNodeTypeName);
  if SameText(Copy(rest, 1, 5), 'node_') then
  begin
    cls := '';
    if (FProject <> nil) and TryStrToInt(Copy(rest, 6, MaxInt), id) then
      cls := FindNodeClassByID(FProject.Root, id);
    if cls = '' then
      cls := FNodeClass;
    Exit(NodeTypeName(cls));
  end;
  if (rest = 'rootnode') then
    Exit('TContextEngineNodeRoot');
  if (rest = 'currenttask') then
    Exit('TTaskBase');
  if (low = 'node') then
    Exit(EffectiveNodeTypeName);
  if (low = 'task') then
    Exit('TTaskBase');
end;

function TEditorIntelliSense.BuildAnalysisSource(const ASrc: string;
  out ALineDelta: Integer; out AHeaderLine: Integer): string;
var
  src, header, defaultDecl, lowLine, line: string;
  lines: TStringList;
  i, firstLine, usesLine, semiLine, p, q: Integer;
  foundSemi: Boolean;
begin
  src := EditorNormalizeLF(ASrc);
  ALineDelta := 0;
  AHeaderLine := 1;
  if StartsWithUnit(src) then
  begin
    Result := InsertDeclsIntoUnit(src);
    Exit;
  end;

  defaultDecl := '';
  if FContext = escNode then
  begin
    if not SourceDeclaresName(src, 'Node') then
      defaultDecl := 'Node: ' + EffectiveNodeTypeName
  end
  else if FContext = escTask then
  begin
    if not SourceDeclaresName(src, 'task') then
      defaultDecl := 'task: TTaskBase'
  end
  else if FContext = escNumber then
  begin
    if not SourceDeclaresName(src, 'NM') then
      defaultDecl := 'NM: TNumberModule'
  end;

  header := 'unit ZCtxEdIS; interface uses System; var Game: TContextGameHost; _EdRecv: TObject;';
  if defaultDecl <> '' then
    header := header + ' ' + defaultDecl + ';';
  header := header + ' implementation';

  lines := TStringList.Create;
  try
    SplitLinesLF(src, lines);
    firstLine := -1;
    for i := 0 to lines.Count - 1 do
    begin
      line := Trim(lines[i]);
      if line <> '' then
      begin
        firstLine := i;
        Break;
      end;
    end;
    usesLine := -1;
    if firstLine >= 0 then
    begin
      lowLine := LowerAscii(TrimLeft(lines[firstLine]));
      if (Copy(lowLine, 1, 4) = 'uses') and
         ((Length(lowLine) = 4) or (lowLine[5] in [' ', #9, ';'])) then
        usesLine := firstLine;
    end;
    if usesLine >= 0 then
    begin
      { 找到 uses 子句的结尾分号；将整段 uses 用单行 header 替代，但保留行数。 }
      foundSemi := False;
      semiLine := usesLine;
      for i := usesLine to lines.Count - 1 do
      begin
        if Pos(';', lines[i]) > 0 then
        begin
          semiLine := i;
          foundSemi := True;
          Break;
        end;
      end;
      if foundSemi then
      begin
        lines[usesLine] := header;
        for i := usesLine + 1 to semiLine do
          lines[i] := '';
        AHeaderLine := usesLine + 1;
        ALineDelta := 0;
        Exit(JoinLinesLF(lines));
      end;
    end;

    { 无 uses：在最前面插入一行 header，编辑器行号整体后移 1 行。 }
    Result := header + #10 + src;
    ALineDelta := 1;
    AHeaderLine := 1;
  finally
    lines.Free;
  end;
end;

function TEditorIntelliSense.TryReplaceReceiver(var ASource: string;
  var ACaretPos: Integer; ACaretByteCol, ARecvStartByte, ARecvLen: Integer;
  const ATypeName: string): Boolean;
var
  typeText, oldType: string;
  typePos, spanStart, delta: Integer;
begin
  Result := False;
  if (ATypeName = '') or (ARecvLen <= 0) or (ACaretPos <= 0) then Exit;
  oldType := '_EdRecv: TObject';
  typeText := '_EdRecv: ' + ATypeName;
  typePos := Pos(oldType, ASource);
  if typePos > 0 then
  begin
    Delete(ASource, typePos, Length(oldType));
    Insert(typeText, ASource, typePos);
    delta := Length(typeText) - Length(oldType);
    if (typePos < ACaretPos) then
      Inc(ACaretPos, delta);
  end;
  spanStart := ACaretPos - (ACaretByteCol - ARecvStartByte);
  if (spanStart < 1) or (spanStart > Length(ASource) + 1) then Exit;
  if spanStart + ARecvLen - 1 > Length(ASource) then Exit;
  Delete(ASource, spanStart, ARecvLen);
  Insert('_EdRecv', ASource, spanStart);
  ACaretPos := ACaretPos - ARecvLen + Length('_EdRecv');
  Result := True;
end;

function TEditorIntelliSense.ProjectSymbolCompletion(
  const AReceiver: string): TEditorCompletionResult;
var
  n: TV2Number;
  i: Integer;
  sym, detail: string;

  procedure AddTasks(ATask: TV2Task);
  var
    k: Integer;
    nm, txt: string;
  begin
    if ATask = nil then Exit;
    nm := string(ATask.Name);
    if nm <> '' then
    begin
      if not SameText(Copy(nm, 1, 2), 'T_') then nm := 'T_' + nm;
      txt := string(ATask.Text);
      if Pos(#10, txt) > 0 then txt := Copy(txt, 1, Pos(#10, txt) - 1);
      Result.Add(nm, '任务 · ' + Trim(txt), zmkProperty);
    end;
    for k := 0 to ATask.Children.Count - 1 do
      AddTasks(TV2Task(ATask.Children[k]));
  end;

  procedure AddNodes(ANode: TV2Node);
  var
    k: Integer;
    txt: string;
  begin
    if ANode = nil then Exit;
    txt := string(ANode.Text);
    if Pos(#10, txt) > 0 then txt := Copy(txt, 1, Pos(#10, txt) - 1);
    Result.Add('Node_' + IntToStr(ANode.ID),
      '节点 · ' + string(ANode.Cls) + ' · ' + Trim(txt), zmkProperty);
    for k := 0 to ANode.Children.Count - 1 do
      AddNodes(TV2Node(ANode.Children[k]));
  end;

begin
  Result := TEditorCompletionResult.Create;
  if FProject = nil then Exit;
  Result.Add('InterfaceEngine', 'property InterfaceEngine: TContextInterfaceDataEngine', zmkProperty);
  for i := 0 to FProject.Numbers.Count - 1 do
  begin
    n := TV2Number(FProject.Numbers[i]);
    sym := string(n.SymbolName);
    if sym = '' then sym := string(n.Name);
    if not SameText(Copy(sym, 1, 3), 'NM_') then sym := 'NM_' + sym;
    detail := '数值 · ' + string(n.Name);
    Result.Add(sym, detail, zmkProperty);
  end;
  AddTasks(FProject.TaskRoot);
  AddNodes(FProject.Root);
end;

function TEditorIntelliSense.QueryMember(const ASrc: string;
  const ALineText: string; AEditorLine, AEditorCharCol: Integer): TEditorCompletionResult;
var
  src, line, token, receiver, analysis, subType, modSrc: string;
  lineStart, caretByteCol, p, q, k, recvStart, recvEnd, recvLen: Integer;
  lineDelta, headerLine, aLine, aPos, i: Integer;
  mc: TZPSMemberCompletion;
  addedExtra: Boolean;
  extra: TEditorCompletionResult;
begin
  Result := TEditorCompletionResult.Create;
  src := EditorNormalizeLF(ASrc);
  line := GetSourceLine(src, AEditorLine, lineStart);
  if ALineText <> '' then
    line := ALineText;
  caretByteCol := CharColToByteCol(line, AEditorCharCol);

  p := caretByteCol - 1;
  while (p >= 1) and IsIdentByte(line[p]) do Dec(p);
  token := Copy(line, p + 1, caretByteCol - p - 1);
  Result.Prefix := token;
  if (p < 1) or (line[p] <> '.') then Exit;
  recvEnd := p - 1;
  while (recvEnd >= 1) and (line[recvEnd] in [' ', #9]) do Dec(recvEnd);
  if recvEnd < 1 then Exit;

  q := recvEnd;
  recvStart := 0;
  while q >= 1 do
  begin
    if IsIdentByte(line[q]) then
    begin
      k := q;
      while (k >= 1) and IsIdentByte(line[k]) do Dec(k);
      recvStart := k + 1;
      // 如果前面是 '.'，继续向前拼链
      k := k;
      while (k >= 1) and (line[k] in [' ', #9]) do Dec(k);
      if (k >= 1) and (line[k] = '.') then
      begin
        q := k - 1;
        while (q >= 1) and (line[q] in [' ', #9]) do Dec(q);
        Continue;
      end;
      Break;
    end
    else
      Break;
  end;
  if (recvStart <= 0) or (recvStart > recvEnd) then Exit;
  receiver := Copy(line, recvStart, recvEnd - recvStart + 1);
  recvLen := Length(receiver);
  Result.ReceiverExpr := receiver;

  analysis := BuildAnalysisSource(src, lineDelta, headerLine);
  aLine := AEditorLine + lineDelta;
  aPos := PosAtLineColByte(analysis, aLine, caretByteCol);
  EnsureEngine;
  mc := nil;
  try
    try
      mc := FEngine.GetMemberCompletionAtPos(analysis, aPos);
    except
      mc := nil;
    end;
    if (mc = nil) or (mc.Members.Count = 0) then
    begin
      subType := ProjectReceiverType(receiver);
      if subType <> '' then
      begin
        mc.Free;
        mc := nil;
        modSrc := analysis;
        k := aPos;
        if TryReplaceReceiver(modSrc, k, caretByteCol, recvStart, recvLen, subType) then
        begin
          try
            mc := FEngine.GetMemberCompletionAtPos(modSrc, k);
          except
            mc := nil;
          end;
        end;
      end;
    end;
    if mc <> nil then
    begin
      Result.ReceiverType := mc.ReceiverType;
      Result.Diagnostic := mc.Diagnostic;
      for i := 0 to mc.Members.Count - 1 do
        Result.Add(mc.Members[i].Name, mc.Members[i].Signature, mc.Members[i].Kind);
    end;
  finally
    mc.Free;
  end;

  { 旧脚本的 Game.<项目符号> 并不在宿主类里，需要把工程符号补进去。 }
  if SameText(Trim(receiver), 'game') then
  begin
    extra := ProjectSymbolCompletion(receiver);
    try
      for i := 0 to High(extra.Items) do
        Result.Add(extra.Items[i].Name, extra.Items[i].Detail, extra.Items[i].Kind);
    finally
      extra.Free;
    end;
    addedExtra := True;
  end
  else
    addedExtra := False;

  Result.SortByName;
end;

function TEditorIntelliSense.QuerySignature(const ASrc: string;
  AEditorLine, AEditorCharCol: Integer; out AResult: TEditorSignature): Boolean;
var
  src, line, callName, receiver, analysis, subType, modSrc: string;
  lineStart, caretByteCol, i, p, e, depth, openPos, nameStart, recvStart, recvEnd: Integer;
  lineDelta, headerLine, aLine, aPos, k: Integer;
  sh: TZPSSignatureHelp;
  c: Char;
begin
  FillChar(AResult, SizeOf(AResult), 0);
  AResult.Available := False;
  Result := False;
  src := EditorNormalizeLF(ASrc);
  line := GetSourceLine(src, AEditorLine, lineStart);
  caretByteCol := CharColToByteCol(line, AEditorCharCol);
  if caretByteCol <= 1 then Exit;
  i := caretByteCol - 1;
  depth := 0;
  openPos := 0;
  while i >= 1 do
  begin
    c := line[i];
    if c = '''' then
    begin
      Dec(i);
      while (i >= 1) and (line[i] <> '''') do Dec(i);
      Dec(i);
      Continue;
    end;
    if c = ')' then
      Inc(depth)
    else if c = '(' then
    begin
      if depth = 0 then
      begin
        openPos := i;
        Break;
      end;
      Dec(depth);
    end;
    Dec(i);
  end;
  if openPos <= 0 then Exit;
  e := openPos - 1;
  while (e >= 1) and (line[e] in [' ', #9]) do Dec(e);
  p := e;
  while (p >= 1) and IsIdentByte(line[p]) do Dec(p);
  nameStart := p + 1;
  callName := Copy(line, nameStart, e - nameStart + 1);
  if callName = '' then Exit;

  recvStart := 0;
  recvEnd := 0;
  receiver := '';
  k := p;
  while (k >= 1) and (line[k] in [' ', #9]) do Dec(k);
  if (k >= 1) and (line[k] = '.') then
  begin
    recvEnd := k - 1;
    while (recvEnd >= 1) and (line[recvEnd] in [' ', #9]) do Dec(recvEnd);
    if recvEnd >= 1 then
    begin
      k := recvEnd;
      while k >= 1 do
      begin
        if IsIdentByte(line[k]) then
        begin
          while (k >= 1) and IsIdentByte(line[k]) do Dec(k);
          recvStart := k + 1;
          while (k >= 1) and (line[k] in [' ', #9]) do Dec(k);
          if (k >= 1) and (line[k] = '.') then
          begin
            Dec(k);
            while (k >= 1) and (line[k] in [' ', #9]) do Dec(k);
            Continue;
          end;
          Break;
        end;
        Break;
      end;
      if recvStart > 0 then
        receiver := Copy(line, recvStart, recvEnd - recvStart + 1);
    end;
  end;

  analysis := BuildAnalysisSource(src, lineDelta, headerLine);
  aLine := AEditorLine + lineDelta;
  aPos := PosAtLineColByte(analysis, aLine, caretByteCol);
  EnsureEngine;
  sh := nil;
  try
    try
      sh := FEngine.GetSignatureHelpAtPos(analysis, aPos);
    except
      sh := nil;
    end;
    if ((sh = nil) or (sh.Signatures.Count = 0)) and (receiver <> '') then
    begin
      subType := ProjectReceiverType(receiver);
      if subType <> '' then
      begin
        sh.Free;
        sh := nil;
        modSrc := analysis;
        k := aPos;
        if TryReplaceReceiver(modSrc, k, caretByteCol, recvStart, Length(receiver), subType) then
        begin
          try
            sh := FEngine.GetSignatureHelpAtPos(modSrc, k);
          except
            sh := nil;
          end;
        end;
      end;
    end;
    if (sh <> nil) and (sh.Signatures.Count > 0) then
    begin
      FillSignature(sh, AResult);
      Result := True;
    end;
  finally
    sh.Free;
  end;
end;

destructor TEditorSymbolSearchResult.Destroy;
begin
  SetLength(Items, 0);
  inherited Destroy;
end;

function TEditorIntelliSense.QueryDeclaration(const ASrc: string;
  AEditorLine, AEditorCharCol: Integer): TEditorDeclaration;
var
  src, line, analysis, origText: string;
  lineStart, dummy, caretByteCol, lineDelta, headerLine, aLine, aPos, origLine: Integer;
  res: TZPSFindDeclarationResult;
  sym: TZPSSymbolInfo;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Line := 0;
  Result.Column := 0;
  src := EditorNormalizeLF(ASrc);
  line := GetSourceLine(src, AEditorLine, lineStart);
  caretByteCol := CharColToByteCol(line, AEditorCharCol);
  analysis := BuildAnalysisSource(src, lineDelta, headerLine);
  aLine := AEditorLine + lineDelta;
  aPos := PosAtLineColByte(analysis, aLine, caretByteCol);
  EnsureEngine;
  res := nil;
  try
    try
      res := FEngine.FindDeclarationAtPos(analysis, aPos);
    except
      res := nil;
    end;
    if res = nil then
    begin
      Result.Diagnostic := '未找到声明。';
      Exit;
    end;
    Result.Found := res.Found;
    Result.Identifier := res.Identifier;
    Result.QualifiedName := res.QualifiedName;
    Result.Diagnostic := res.Diagnostic;
    Result.MatchCount := res.Symbols.Count;
    sym := res.Symbol;
    if sym = nil then Exit;
    if Result.Identifier = '' then Result.Identifier := sym.Name;
    if Result.QualifiedName = '' then Result.QualifiedName := sym.QualifiedName;
    if Result.QualifiedName = '' then Result.QualifiedName := sym.Name;
    Result.KindName := sym.KindName;
    Result.Signature := sym.Signature;
    Result.TypeName := sym.TypeName;
    Result.ReturnType := sym.ReturnType;
    Result.UnitName := sym.UnitName;
    Result.DeclaringType := sym.DeclaringType;
    Result.IsLocal := sym.IsLocal;
    Result.IsInherited := sym.IsInherited;
    Result.IsStatic := sym.IsStatic;
    Result.IsClassMember := sym.IsClassMember;
    Result.IsOverload := sym.IsOverload;
    origLine := sym.Line - lineDelta;
    if (sym.Line > 0) and (sym.Line <> headerLine) and (origLine >= 1) then
    begin
      origText := GetSourceLine(src, origLine, dummy);
      if Pos('_EdRecv', origText) = 0 then
      begin
        Result.Jumpable := True;
        Result.Line := origLine;
        Result.Column := ByteColToCharCol(origText, sym.Column);
      end;
    end;
  finally
    res.Free;
  end;
end;

function TEditorIntelliSense.QuerySymbols(const ASrc, AQuery: string;
  AMaxResults: Integer): TEditorSymbolSearchResult;
var
  src, analysis, origText: string;
  lineDelta, headerLine, i, j, origLine, k, total: Integer;
  res: TZPSSymbolSearchResult;
  sym: TZPSSymbolInfo;
  item, tmp: TEditorSymbolItem;
  items: array of TEditorSymbolItem;
begin
  Result := TEditorSymbolSearchResult.Create;
  Result.Query := Trim(AQuery);
  if Result.Query = '' then
  begin
    Result.Diagnostic := '输入关键字搜索脚本和 uses 单元中的声明。';
    Exit;
  end;
  if AMaxResults < 1 then AMaxResults := 200;
  src := EditorNormalizeLF(ASrc);
  analysis := BuildAnalysisSource(src, lineDelta, headerLine);
  EnsureEngine;
  res := nil;
  try
    try
      res := FEngine.SearchSymbols(analysis, Result.Query, AMaxResults + 32);
    except
      res := nil;
    end;
    if res = nil then
    begin
      Result.Diagnostic := '符号搜索失败。';
      Exit;
    end;
    Result.TotalMatches := res.TotalMatches;
    Result.Truncated := res.Truncated;
    Result.Diagnostic := res.Diagnostic;
    SetLength(items, 0);
    for i := 0 to res.Symbols.Count - 1 do
    begin
      sym := res.Symbols[i];
      if sym = nil then Continue;
      if (sym.Line > 0) and ((sym.Line = headerLine) or (sym.Line - lineDelta < 1)) then
        Continue;
      FillChar(item, SizeOf(item), 0);
      item.Name := sym.Name;
      item.QualifiedName := sym.QualifiedName;
      if item.QualifiedName = '' then item.QualifiedName := sym.Name;
      item.KindName := sym.KindName;
      item.Signature := sym.Signature;
      item.UnitName := sym.UnitName;
      item.DeclaringType := sym.DeclaringType;
      item.IsLocal := sym.IsLocal;
      item.IsInherited := sym.IsInherited;
      item.IsStatic := sym.IsStatic;
      item.IsClassMember := sym.IsClassMember;
      item.IsOverload := sym.IsOverload;
      if sym.Line > 0 then
      begin
        origLine := sym.Line - lineDelta;
        origText := GetSourceLine(src, origLine, k);
        if Pos('_EdRecv', origText) = 0 then
        begin
          item.Jumpable := True;
          item.Line := origLine;
          item.Column := ByteColToCharCol(origText, sym.Column);
        end;
      end;
      SetLength(items, Length(items) + 1);
      items[High(items)] := item;
    end;
    { 源码内声明按行号排序；宿主/内置符号（无源码位置）排到最后。 }
    for i := 1 to High(items) do
    begin
      tmp := items[i];
      j := i - 1;
      while j >= 0 do
      begin
        if items[j].Jumpable = tmp.Jumpable then
        begin
          if tmp.Jumpable then
          begin
            if (items[j].Line < tmp.Line) or
               ((items[j].Line = tmp.Line) and (CompareText(items[j].Name, tmp.Name) <= 0)) then
              Break;
          end
          else if CompareText(items[j].Name, tmp.Name) <= 0 then
            Break;
        end
        else if items[j].Jumpable then
          Break;
        items[j + 1] := items[j];
        Dec(j);
      end;
      items[j + 1] := tmp;
    end;
    total := Length(items);
    if total > AMaxResults then total := AMaxResults;
    SetLength(Result.Items, total);
    for i := 0 to total - 1 do
      Result.Items[i] := items[i];
  finally
    res.Free;
  end;
end;

function CleanParamText(const ADisplayText: string): string;
var
  s: string;
  i, p: Integer;
begin
  s := Trim(ADisplayText);
  if (Length(s) >= 3) and (s[1] = 'A') then
  begin
    i := 2;
    while (i <= Length(s)) and (s[i] in ['0'..'9']) do Inc(i);
    if (i > 2) and (i <= Length(s)) and (s[i] = ':') then
    begin
      p := i;
      Inc(p);
      while (p <= Length(s)) and (s[p] in [' ', #9]) do Inc(p);
      s := Trim(Copy(s, p, MaxInt));
    end;
  end;
  Result := s;
end;

procedure TEditorIntelliSense.FillSignature(const ASig: TZPSSignatureHelp;
  var AResult: TEditorSignature);
var
  idx, i, p: Integer;
  sig: TZPSSignatureInfo;
  txt: string;
begin
  AResult.Available := True;
  AResult.CallName := ASig.CallName;
  AResult.OverloadCount := ASig.Signatures.Count;
  idx := ASig.ActiveSignature;
  if (idx < 0) or (idx >= ASig.Signatures.Count) then idx := 0;
  AResult.ActiveIndex := idx + 1;
  sig := ASig.Signatures[idx];
  AResult.Name := sig.Name;
  AResult.ReturnType := sig.ReturnType;
  AResult.SignatureText := sig.SignatureText;
  AResult.ActiveParam := ASig.ActiveParameter;
  txt := Trim(sig.SignatureText);
  p := Pos('(', txt);
  if p > 0 then
    AResult.Title := Trim(Copy(txt, 1, p - 1))
  else
    AResult.Title := Trim(txt);
  if AResult.Title = '' then
    AResult.Title := sig.Name;
  SetLength(AResult.Params, sig.Params.Count);
  for i := 0 to sig.Params.Count - 1 do
    AResult.Params[i] := CleanParamText(sig.Params[i].DisplayText);
end;

end.