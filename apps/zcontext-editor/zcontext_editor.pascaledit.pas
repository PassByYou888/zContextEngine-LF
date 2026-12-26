unit zcontext_editor.pascaledit;

{ 面向旧 TextGame/Z 系剧本的轻量 PascalScript 代码编辑器控件。
  - 行号、当前行高亮、Pascal 语法高亮、诊断行标记
  - '.' 成员补全、Ctrl+空格 通用补全、'(' 参数签名提示
  - 所有 UI 由 .lfm 声明本控件，控件自身只负责编辑绘制与键盘交互 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Math, Controls, Graphics, LCLType, Clipbrd, Types,
  zcontext_editor.visuals;

type
  TEditorToken = record
    StartPos: Integer;
    LenBytes: Integer;
    Color: TColor;
    Style: TFontStyles;
  end;
  TEditorTokenArray = array of TEditorToken;

  TEditorDiag = record
    Line: Integer;
    Col: Integer;
    Msg: string;
  end;

  TPascalEditor = class(TCustomControl)
  private
    FText: UTF8String;
    FCaretPos: Integer;
    FAnchorPos: Integer;
    FTopLine: Integer;
    FScrollX: Integer;
    FLineHeight: Integer;
    FCharWidth: Integer;
    FReadOnly: Boolean;
    FModified: Boolean;
    FThemeDark: Boolean;
    FOnChange: TNotifyEvent;
    FOnCaretChanged: TNotifyEvent;
    FProjectSymbols: TStringList;
    FAllCandidates: TStringList;
    FCompletionItems: TStringList;
    FCompletionVisible: Boolean;
    FCompletionSelected: Integer;
    FCompletionFirst: Integer;
    FCompletionPrefixStart: Integer;
    FCompletionX: Integer;
    FCompletionY: Integer;
    FCompletionW: Integer;
    FCompletionH: Integer;
    FSignatureVisible: Boolean;
    FSignatureText: string;
    FDiags: array of TEditorDiag;
    FDiagText: string;
    FDiagOk: Boolean;
    FPainting: Boolean;
    FSelecting: Boolean;
    function GetPal: TEditorPalette;
    function GetSourceText: string;
    function GetLineCount: Integer;
    procedure LineRange(ALine: Integer; out AStartPos, AEndPos: Integer);
    function LineText(ALine: Integer): UTF8String;
    procedure PosToLineCol(APos: Integer; out ALine, ACol: Integer);
    function LineStartPos(ALine: Integer): Integer;
    function LineLengthBytes(ALine: Integer): Integer;
    function CharLenAt(APos: Integer): Integer;
    function NextCharPos(APos: Integer): Integer;
    function PrevCharPos(APos: Integer): Integer;
    function SelStartPos: Integer;
    function SelEndPos: Integer;
    function HasSelection: Boolean;
    procedure ClampCaret;
    procedure NormalizeSel;
    procedure DoCaretChanged;
    procedure DoChanged;
    procedure HideCompletion;
    procedure HideSignature;
    procedure UpdateMetrics;
    function TextAreaRect: TRect;
    function GutterWidth: Integer;
    procedure EnsureCaretVisible;
    procedure ScrollToCaretLine;
    procedure DeleteSelection;
    procedure InsertRaw(const S: UTF8String; ATriggerPopup: Boolean);
    procedure DoBackspace;
    procedure DoDelete;
    procedure InsertNewLine;
    procedure DoTab;
    procedure MoveCaret(ANewPos: Integer; AShift: Boolean);
    procedure MoveCaretVertical(ADelta: Integer; AShift: Boolean);
    procedure MoveCaretToLineEdge(AEnd: Boolean; AShift: Boolean);
    procedure MoveCaretByWord(ADir: Integer; AShift: Boolean);
    procedure SetCaretFromPoint(X, Y: Integer; AShift: Boolean);
    function CaretPixelPos(out AX, AY: Integer): Boolean;
    function PrefixPixelWidth(const ALineText: UTF8String; AByteCount: Integer): Integer;
    function ExpandTabs(const S: UTF8String): UTF8String;
    function StateBeforeLine(ALine: Integer): Integer;
    function TokenizeLine(const ALine: UTF8String; var AState: Integer): TEditorTokenArray;
    procedure PaintLineTokens(ACanvas: TCanvas; const ATokens: TEditorTokenArray;
      const ALine: UTF8String; AX, AY: Integer);
    procedure PaintCompletion(ACanvas: TCanvas);
    procedure PaintSignature(ACanvas: TCanvas);
    procedure PaintDiagnostics(ACanvas: TCanvas);
    procedure PaintScrollbar(ACanvas: TCanvas);
    function KindColor(const AKind: string): TColor;
    procedure AddCandidate(AList: TStringList; const AInsert, ADisplay, AKind, ADetail: string);
    procedure AddGeneralCandidates(AList: TStringList);
    procedure AddMemberCandidates(AList: TStringList; const AQualifier: string);
    procedure CollectCandidates(AQualifier: string);
    procedure ApplyCompletionFilter;
    procedure EnsureCompletionVisible;
    function CurrentWordPrefix(out AWordStart: Integer): string;
    function QualifierBefore(const ADotPos: Integer): string;
    procedure TriggerMemberCompletion;
    procedure TriggerSignatureForCurrentCall;
    function SignatureForIdent(const AIdent, AQualifier: string): string;
    function CandidateField(const ALine: string; AIndex: Integer): string;
    procedure AcceptCompletion;
    procedure MoveCompletionSelection(ADelta: Integer);
    function DiagIndexForLine(ALine: Integer): Integer;
    procedure SetThemeDark(const AValue: Boolean);
    procedure SetReadOnly(const AValue: Boolean);
    procedure SetModified(const AValue: Boolean);
  protected
    procedure Paint; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure UTF8KeyPress(var UTF8Key: TUTF8Char); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
    procedure Resize; override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetSourceText(const AValue: string);
    procedure SetProjectSymbols(ASymbols: TStrings);
    procedure SetLines(ALines: TStrings);
    procedure GetLines(ALines: TStrings);
    procedure FocusEditor;
    procedure MarkSaved;
    procedure ClearDiagnostics;
    procedure SetDiagnostics(const AReport: string; AOk: Boolean);
    procedure ShowCompletion(AMember: Boolean = False);
    procedure ShowSignatureForCurrentCall;
    function ValidateLocalLint(out AReport: string): Boolean;
    property SourceText: string read GetSourceText write SetSourceText;
    property Modified: Boolean read FModified write SetModified;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly;
    property DarkTheme: Boolean read FThemeDark write SetThemeDark;
    property DiagnosticsText: string read FDiagText;
    property DiagnosticsOk: Boolean read FDiagOk;
  published
    property Align;
    property Anchors;
    property Color;
    property Enabled;
    property Font;
    property ParentColor;
    property ParentFont;
    property TabOrder;
    property TabStop;
    property Visible;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnCaretChanged: TNotifyEvent read FOnCaretChanged write FOnCaretChanged;
  end;

function LineColFromOffset(const AText: UTF8String; AOffset: Integer; out ALine, ACol: Integer): Boolean;

implementation

uses
  zcontext_editor.scriptcheck;

const
  GutterBaseWidth = 52;
  FontNameCode = 'Consolas';
  { 补全弹窗统一尺寸：单行 28px、内边距 6px、底部操作栏 24px、最多 9 行 }
  CompletionRowH = 28;
  CompletionPad = 6;
  CompletionFooterH = 24;
  CompletionMaxRows = 9;

function IsIdentStartChar(c: Char): Boolean; inline;
begin
  Result := (c = '_') or (c in ['A'..'Z', 'a'..'z']);
end;

function IsIdentChar2(c: Char): Boolean; inline;
begin
  Result := IsIdentStartChar(c) or (c in ['0'..'9']);
end;

function InWordList(const w: string; const AList: array of string): Boolean;
var
  i: Integer;
begin
  for i := 0 to High(AList) do
    if w = AList[i] then
    begin
      Result := True;
      Exit;
    end;
  Result := False;
end;

function IsPascalKeyword(const w: string): Boolean;
const
  Words: array[0..74] of string = (
    'and', 'array', 'as', 'asm', 'begin', 'case', 'class', 'const', 'constructor',
    'destructor', 'dispinterface', 'div', 'do', 'downto', 'else', 'end', 'except',
    'exit', 'export', 'exports', 'false', 'file', 'finalization', 'finally', 'for',
    'function', 'goto', 'if', 'implementation', 'in', 'inherited', 'initialization',
    'inline', 'interface', 'is', 'label', 'library', 'mod', 'nil', 'not', 'object',
    'of', 'or', 'out', 'packed', 'procedure', 'program', 'property', 'raise',
    'record', 'repeat', 'resourcestring', 'set', 'shl', 'shr', 'string', 'then',
    'threadvar', 'to', 'true', 'try', 'type', 'unit', 'until', 'uses', 'var',
    'while', 'with', 'xor', 'break', 'continue', 'static', 'virtual', 'overload',
    'override'
  );
begin
  Result := InWordList(w, Words);
end;

function IsPascalTypeName(const w: string): Boolean;
const
  Words: array[0..50] of string = (
    'integer', 'int64', 'cardinal', 'longint', 'smallint', 'shortint', 'byte',
    'word', 'dword', 'qword', 'single', 'double', 'extended', 'real', 'currency',
    'boolean', 'bytebool', 'wordbool', 'longbool', 'char', 'widechar', 'ansichar',
    'string', 'ansistring', 'widestring', 'unicodestring', 'shortstring',
    'variant', 'olevariant', 'tobject', 'tpersistent', 'tcomponent', 'tstrings',
    'tstringlist', 'tcollection', 'tstream', 'tmemorystream', 'tfileStream',
    'tdatetime', 'tcolor', 'trect', 'tpoint', 'tsize', 'tcontextengineNode',
    'tcontextengineNodebase', 'tcontextengineInteractiveNode',
    'tcontextengineInteractiveSubNode', 'tcontextengineNodeRoot', 'ttaskbase',
    'ttaskfortimeclock', 'tnumbermodule'
  );
begin
  Result := InWordList(w, Words);
end;

function IsHostIdent(const w: string): Boolean;
const
  Words: array[0..19] of string = (
    'game', 'instance', 'node', 'task', 'nm', 'hostgame', 'selfobject',
    'uvget', 'uvset', 'nmvartostr', 'deletefirststr', 'randomrange',
    'incmillisecond', 'longdatetostr', 'longtimetostr', 'strtolongdatetime',
    'dateyearof', 'datemonthof', 'datedayof', 'timehourof'
  );
begin
  Result := InWordList(w, Words) or
    ((Copy(w, 1, 3) = 'nm_') or (Copy(w, 1, 2) = 't_') or (Copy(w, 1, 5) = 'node_'));
end;

function CandidateKindLabel(const AKind: string): string;
begin
  Result := AKind;
end;

function TPascalEditor.GetPal: TEditorPalette;
begin
  Result := MakeEditorPalette(FThemeDark);
end;

constructor TPascalEditor.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csClickEvents, csDoubleClicks];
  TabStop := True;
  DoubleBuffered := True;
  Cursor := crIBeam;
  FText := '';
  FCaretPos := 1;
  FAnchorPos := 1;
  FTopLine := 0;
  FScrollX := 0;
  FLineHeight := 18;
  FCharWidth := 8;
  FReadOnly := False;
  FModified := False;
  FThemeDark := False;
  FSignatureVisible := False;
  FCompletionVisible := False;
  FSelecting := False;
  FProjectSymbols := TStringList.Create;
  FAllCandidates := TStringList.Create;
  FCompletionItems := TStringList.Create;
  Font.Name := FontNameCode;
  Font.Height := -15;
  Font.Color := $00201A16;
end;

destructor TPascalEditor.Destroy;
begin
  FCompletionItems.Free;
  FAllCandidates.Free;
  FProjectSymbols.Free;
  inherited Destroy;
end;

procedure TPascalEditor.UpdateMetrics;
begin
  Canvas.Font.Assign(Font);
  FLineHeight := Canvas.TextHeight('国Ag') + 4;
  if FLineHeight < 16 then FLineHeight := 16;
  FCharWidth := Canvas.TextWidth('M');
  if FCharWidth < 4 then FCharWidth := 7;
end;

function TPascalEditor.GutterWidth: Integer;
begin
  Result := GutterBaseWidth;
end;

function TPascalEditor.TextAreaRect: TRect;
begin
  Result := Rect(GutterWidth, 0, ClientWidth, ClientHeight);
end;

function TPascalEditor.GetSourceText: string;
begin
  Result := string(FText);
end;

procedure TPascalEditor.SetSourceText(const AValue: string);
var
  s: UTF8String;
  i: Integer;
begin
  s := UTF8String(AValue);
  if (Length(s) >= 3) and (s[1] = #$EF) and (s[2] = #$BB) and (s[3] = #$BF) then
    Delete(s, 1, 3);
  s := StringReplace(s, #13#10, #10, [rfReplaceAll]);
  s := StringReplace(s, #13, #10, [rfReplaceAll]);
  FText := s;
  FCaretPos := 1;
  FAnchorPos := 1;
  FTopLine := 0;
  FScrollX := 0;
  FModified := False;
  FCompletionVisible := False;
  FSignatureVisible := False;
  ClearDiagnostics;
  Invalidate;
  DoCaretChanged;

end;

procedure TPascalEditor.SetLines(ALines: TStrings);
begin
  if ALines = nil then
    SetSourceText('')
  else
    SetSourceText(ALines.Text);
end;

procedure TPascalEditor.GetLines(ALines: TStrings);
var
  i, startPos: Integer;
  s: UTF8String;
begin
  if ALines = nil then Exit;
  // Preserve a trailing empty line while splitting on LF.
  ALines.BeginUpdate;
  try
    ALines.Clear;
    if FText = '' then
    begin
      ALines.Add('');
      Exit;
    end;
    startPos := 1;
    for i := 1 to Length(FText) do
      if FText[i] = #10 then
      begin
        s := Copy(FText, startPos, i - startPos);
        ALines.Add(string(s));
        startPos := i + 1;
      end;
    if startPos <= Length(FText) then
    begin
      s := Copy(FText, startPos, Length(FText) - startPos + 1);
      ALines.Add(string(s));
    end;
  finally
    ALines.EndUpdate;
  end;
end;

function TPascalEditor.GetLineCount: Integer;
var
  i: Integer;
begin
  Result := 1;
  for i := 1 to Length(FText) do
    if FText[i] = #10 then Inc(Result);
end;

procedure TPascalEditor.LineRange(ALine: Integer; out AStartPos, AEndPos: Integer);
var
  i, cur: Integer;
begin
  if ALine < 0 then ALine := 0;
  cur := 0;
  AStartPos := 1;
  for i := 1 to Length(FText) do
  begin
    if cur = ALine then
    begin
      AStartPos := i;
      Break;
    end;
    if FText[i] = #10 then
    begin
      Inc(cur);
      if cur = ALine then
      begin
        AStartPos := i + 1;
        Break;
      end;
    end;
  end;
  if cur < ALine then
  begin
    AStartPos := Length(FText) + 1;
    AEndPos := AStartPos;
    Exit;
  end;
  // Find line end from AStartPos.
  AEndPos := AStartPos;
  while (AEndPos <= Length(FText)) and (FText[AEndPos] <> #10) do
    Inc(AEndPos);
  // AEndPos points at LF or Len+1; exclusive end is AEndPos.
end;

function TPascalEditor.LineStartPos(ALine: Integer): Integer;
var
  e: Integer;
begin
  LineRange(ALine, Result, e);
end;

function TPascalEditor.LineLengthBytes(ALine: Integer): Integer;
var
  s, e: Integer;
begin
  LineRange(ALine, s, e);
  Result := e - s;
end;

function TPascalEditor.LineText(ALine: Integer): UTF8String;
var
  s, e: Integer;
begin
  LineRange(ALine, s, e);
  Result := Copy(FText, s, e - s);
end;

procedure TPascalEditor.PosToLineCol(APos: Integer; out ALine, ACol: Integer);
var
  i: Integer;
begin
  if APos < 1 then APos := 1;
  if APos > Length(FText) + 1 then APos := Length(FText) + 1;
  ALine := 0;
  ACol := 0;
  for i := 1 to APos - 1 do
  begin
    if FText[i] = #10 then
    begin
      Inc(ALine);
      ACol := 0;
    end
    else
      Inc(ACol);
  end;
end;

function TPascalEditor.CharLenAt(APos: Integer): Integer;
var
  b: Byte;
  n: Integer;
begin
  if (APos < 1) or (APos > Length(FText)) then
  begin
    Result := 0;
    Exit;
  end;
  b := Ord(FText[APos]);
  if b < $80 then n := 1
  else if (b and $E0) = $C0 then n := 2
  else if (b and $F0) = $E0 then n := 3
  else if (b and $F8) = $F0 then n := 4
  else n := 1;
  if APos + n - 1 > Length(FText) + 1 then n := 1;
  Result := n;
end;

function TPascalEditor.NextCharPos(APos: Integer): Integer;
begin
  if APos > Length(FText) then
    Result := Length(FText) + 1
  else
    Result := APos + CharLenAt(APos);
  if Result > Length(FText) + 1 then Result := Length(FText) + 1;
end;

function TPascalEditor.PrevCharPos(APos: Integer): Integer;
begin
  if APos <= 1 then
    Result := 1
  else
  begin
    Result := APos - 1;
    while (Result > 1) and ((Ord(FText[Result]) and $C0) = $80) do
      Dec(Result);
  end;
end;

function TPascalEditor.SelStartPos: Integer;
begin
  if FCaretPos <= FAnchorPos then Result := FCaretPos else Result := FAnchorPos;
end;

function TPascalEditor.SelEndPos: Integer;
begin
  if FCaretPos >= FAnchorPos then Result := FCaretPos else Result := FAnchorPos;
end;

function TPascalEditor.HasSelection: Boolean;
begin
  Result := FCaretPos <> FAnchorPos;
end;

procedure TPascalEditor.ClampCaret;
begin
  if FCaretPos < 1 then FCaretPos := 1;
  if FCaretPos > Length(FText) + 1 then FCaretPos := Length(FText) + 1;
  if FAnchorPos < 1 then FAnchorPos := 1;
  if FAnchorPos > Length(FText) + 1 then FAnchorPos := Length(FText) + 1;
end;

procedure TPascalEditor.NormalizeSel;
begin
  ClampCaret;
end;

procedure TPascalEditor.DoChanged;
begin
  FModified := True;
  if Assigned(FOnChange) then FOnChange(Self);
  Invalidate;
end;

procedure TPascalEditor.DoCaretChanged;
begin
  if Assigned(FOnCaretChanged) then FOnCaretChanged(Self);
end;

procedure TPascalEditor.HideCompletion;
begin
  if FCompletionVisible then
  begin
    FCompletionVisible := False;
    FCompletionItems.Clear;
    FAllCandidates.Clear;
    Invalidate;
  end;
end;

procedure TPascalEditor.HideSignature;
begin
  if FSignatureVisible then
  begin
    FSignatureVisible := False;
    FSignatureText := '';
    Invalidate;
  end;
end;

function TPascalEditor.ExpandTabs(const S: UTF8String): UTF8String;
var
  i, col, stop: Integer;
  c: Char;
begin
  Result := '';
  col := 0;
  i := 1;
  while i <= Length(S) do
  begin
    c := S[i];
    if c = #9 then
    begin
      stop := ((col div 4) + 1) * 4;
      while col < stop do
      begin
        Result := Result + ' ';
        Inc(col);
      end;
      Inc(i);
    end
    else
    begin
      Result := Result + c;
      if (Ord(c) and $C0) <> $80 then Inc(col);
      Inc(i);
    end;
  end;
end;

function TPascalEditor.PrefixPixelWidth(const ALineText: UTF8String; AByteCount: Integer): Integer;
var
  s: UTF8String;
  i: Integer;
begin
  if AByteCount <= 0 then Exit(0);
  if AByteCount > Length(ALineText) then AByteCount := Length(ALineText);
  s := Copy(ALineText, 1, AByteCount);
  // expand tabs while keeping order
  Result := 0;
  i := 1;
  while i <= Length(s) do
  begin
    if s[i] = #9 then
    begin
      // Tab stop is a multiple of 4 characters; use 4 * char width approximation.
      Result := Result + 4 * FCharWidth;
      Inc(i);
    end
    else
      Inc(i);
  end;
  Canvas.Font.Assign(Font);
  Canvas.Font.Style := [];
  if s <> '' then
    Result := Canvas.TextWidth(ExpandTabs(s));
end;

function TPascalEditor.CaretPixelPos(out AX, AY: Integer): Boolean;
var
  lineNo, colNo: Integer;
  rawLine: UTF8String;
begin
  PosToLineCol(FCaretPos, lineNo, colNo);
  rawLine := LineText(lineNo);
  AX := GutterWidth + 8 - FScrollX + PrefixPixelWidth(rawLine, colNo);
  AY := 4 + (lineNo - FTopLine) * FLineHeight;
  Result := (lineNo >= FTopLine) and (AY < ClientHeight);
end;

procedure TPascalEditor.EnsureCaretVisible;
var
  lineNo, colNo, visible, caretX, caretY, areaW: Integer;
  rawLine: UTF8String;
begin
  PosToLineCol(FCaretPos, lineNo, colNo);
  visible := (ClientHeight - 4) div FLineHeight;
  if visible < 1 then visible := 1;
  if lineNo < FTopLine then FTopLine := lineNo;
  if lineNo >= FTopLine + visible then FTopLine := lineNo - visible + 1;
  if FTopLine < 0 then FTopLine := 0;
  rawLine := LineText(lineNo);
  caretX := PrefixPixelWidth(rawLine, colNo);
  areaW := ClientWidth - GutterWidth - 20;
  if areaW < 80 then areaW := 80;
  if caretX - FScrollX > areaW then
    FScrollX := caretX - areaW + 40;
  if caretX - FScrollX < 0 then
    FScrollX := caretX - 8;
  if FScrollX < 0 then FScrollX := 0;
  if caretX < 0 then ;
  caretY := lineNo;
  if caretY < 0 then ;
end;

procedure TPascalEditor.ScrollToCaretLine;
begin
  EnsureCaretVisible;
end;

procedure TPascalEditor.MoveCaret(ANewPos: Integer; AShift: Boolean);
begin
  if not AShift then
    FAnchorPos := ANewPos;
  FCaretPos := ANewPos;
  ClampCaret;
  if not AShift then FAnchorPos := FCaretPos;
  HideCompletion;
  HideSignature;
  EnsureCaretVisible;
  Invalidate;
  DoCaretChanged;
end;

procedure TPascalEditor.MoveCaretVertical(ADelta: Integer; AShift: Boolean);
var
  lineNo, colNo, newLine, newPos: Integer;
begin
  PosToLineCol(FCaretPos, lineNo, colNo);
  newLine := lineNo + ADelta;
  if newLine < 0 then newLine := 0;
  if newLine >= GetLineCount then newLine := GetLineCount - 1;
  if colNo > LineLengthBytes(newLine) then colNo := LineLengthBytes(newLine);
  newPos := LineStartPos(newLine) + colNo;
  MoveCaret(newPos, AShift);
end;

procedure TPascalEditor.MoveCaretToLineEdge(AEnd: Boolean; AShift: Boolean);
var
  lineNo, colNo, startPos, len, p: Integer;
begin
  PosToLineCol(FCaretPos, lineNo, colNo);
  startPos := LineStartPos(lineNo);
  len := LineLengthBytes(lineNo);
  if AEnd then
    p := startPos + len
  else
  begin
    // Home: first non-space position, then column 0 when already there.
    p := startPos;
    while (p < startPos + len) and (FText[p] in [' ', #9]) do Inc(p);
    if p = FCaretPos then p := startPos;
    if colNo = 0 then p := startPos;
  end;
  MoveCaret(p, AShift);
end;

procedure TPascalEditor.MoveCaretByWord(ADir: Integer; AShift: Boolean);
var
  p: Integer;
begin
  p := FCaretPos;
  if ADir < 0 then
  begin
    p := PrevCharPos(p);
    while (p > 1) and (FText[p] in [' ', #9, #10]) do p := PrevCharPos(p);
    while (p > 1) and IsIdentChar2(FText[p]) do p := PrevCharPos(p);
    if (p > 1) and not IsIdentChar2(FText[p]) then p := NextCharPos(p);
    if p = 1 then p := 1;
  end
  else
  begin
    while (p <= Length(FText)) and IsIdentChar2(FText[p]) do p := NextCharPos(p);
    while (p <= Length(FText)) and (FText[p] in [' ', #9, #10]) do p := NextCharPos(p);
  end;
  MoveCaret(p, AShift);
end;

procedure TPascalEditor.DeleteSelection;
var
  s, e: Integer;
begin
  if not HasSelection then Exit;
  s := SelStartPos;
  e := SelEndPos;
  Delete(FText, s, e - s);
  FCaretPos := s;
  FAnchorPos := s;
  ClampCaret;
end;

procedure TPascalEditor.InsertRaw(const S: UTF8String; ATriggerPopup: Boolean);
begin
  if FReadOnly then Exit;
  DeleteSelection;
  FText := Copy(FText, 1, FCaretPos - 1) + S + Copy(FText, FCaretPos, Length(FText) - FCaretPos + 1);
  Inc(FCaretPos, Length(S));
  FAnchorPos := FCaretPos;
  ClampCaret;
  EnsureCaretVisible;
  DoChanged;
  DoCaretChanged;
  if ATriggerPopup then ;
end;

procedure TPascalEditor.DoBackspace;
var
  s, e: Integer;
begin
  if FReadOnly then Exit;
  if HasSelection then
  begin
    DeleteSelection;
    DoChanged;
    DoCaretChanged;
    Exit;
  end;
  if FCaretPos <= 1 then Exit;
  e := FCaretPos;
  s := PrevCharPos(FCaretPos);
  Delete(FText, s, e - s);
  FCaretPos := s;
  FAnchorPos := s;
  DoChanged;
  DoCaretChanged;
end;

procedure TPascalEditor.DoDelete;
var
  e: Integer;
begin
  if FReadOnly then Exit;
  if HasSelection then
  begin
    DeleteSelection;
    DoChanged;
    DoCaretChanged;
    Exit;
  end;
  if FCaretPos > Length(FText) then Exit;
  e := NextCharPos(FCaretPos);
  Delete(FText, FCaretPos, e - FCaretPos);
  FAnchorPos := FCaretPos;
  DoChanged;
  DoCaretChanged;
end;

procedure TPascalEditor.InsertNewLine;
var
  lineNo, colNo, s, p, lastWordStart: Integer;
  prefix, trimmed, lw, indent: UTF8String;
  i: Integer;
begin
  if FReadOnly then Exit;
  PosToLineCol(FCaretPos, lineNo, colNo);
  s := LineStartPos(lineNo);
  prefix := Copy(FText, s, FCaretPos - s);
  indent := '';
  i := 1;
  while (i <= Length(prefix)) and (prefix[i] in [' ', #9]) do
  begin
    indent := indent + prefix[i];
    Inc(i);
  end;
  trimmed := TrimRight(string(prefix));
  lastWordStart := Length(trimmed);
  while (lastWordStart > 0) and not IsIdentChar2(trimmed[lastWordStart]) do
    Dec(lastWordStart);
  p := lastWordStart;
  while (p > 0) and IsIdentChar2(trimmed[p]) do Dec(p);
  lw := LowerCase(Copy(trimmed, p + 1, lastWordStart - p));
  if InWordList(lw, ['begin', 'then', 'do', 'else', 'repeat', 'try']) then
    indent := indent + '  ';
  InsertRaw(#10 + indent, False);
end;

procedure TPascalEditor.DoTab;
begin
  if not FReadOnly then
    InsertRaw('  ', False);
end;

procedure TPascalEditor.SetThemeDark(const AValue: Boolean);
begin
  if FThemeDark = AValue then Exit;
  FThemeDark := AValue;
  Invalidate;
end;

procedure TPascalEditor.SetReadOnly(const AValue: Boolean);
begin
  if FReadOnly = AValue then Exit;
  FReadOnly := AValue;
  Invalidate;
end;

procedure TPascalEditor.SetModified(const AValue: Boolean);
begin
  FModified := AValue;
end;

procedure TPascalEditor.MarkSaved;
begin
  FModified := False;
end;

procedure TPascalEditor.SetProjectSymbols(ASymbols: TStrings);
begin
  FProjectSymbols.BeginUpdate;
  try
    FProjectSymbols.Clear;
    if ASymbols <> nil then
      FProjectSymbols.Assign(ASymbols);
  finally
    FProjectSymbols.EndUpdate;
  end;
end;

procedure TPascalEditor.FocusEditor;
begin
  if CanFocus then SetFocus;
end;

procedure TPascalEditor.ClearDiagnostics;
begin
  SetLength(FDiags, 0);
  FDiagText := '';
  FDiagOk := True;
  Invalidate;
end;

procedure TPascalEditor.SetDiagnostics(const AReport: string; AOk: Boolean);
var
  lines: TStringList;
  i, p, lineNo, colNo, colonPos: Integer;
  s, head: string;
  diag: TEditorDiag;

  function ReadNum(var idx: Integer): Integer;
  var
    st: Integer;
  begin
    Result := 0;
    while (idx <= Length(s)) and (s[idx] in [' ', #9]) do Inc(idx);
    st := idx;
    while (idx <= Length(s)) and (s[idx] >= '0') and (s[idx] <= '9') do
    begin
      Result := Result * 10 + Ord(s[idx]) - Ord('0');
      Inc(idx);
    end;
    if idx = st then Result := 0;
  end;

begin
  FDiagOk := AOk;
  FDiagText := AReport;
  SetLength(FDiags, 0);
  if not AOk and (AReport <> '') then
  begin
    lines := TStringList.Create;
    try
      lines.Text := AReport;
      for i := 0 to lines.Count - 1 do
      begin
        s := Trim(lines[i]);
        if s = '' then Continue;
        lineNo := 0;
        colNo := 0;
        head := s;
        if (Pos('第 ', s) = 1) and (Pos('行', s) > 0) then
        begin
          p := 3;
          lineNo := ReadNum(p);
          while (p <= Length(s)) and (s[p] <> '行') do Inc(p);
          if p <= Length(s) then Inc(p);
          while (p <= Length(s)) and (s[p] in [' ', ',']) do Inc(p);
          if Copy(s, p, 4) = '第 ' then
          begin
            p := p + 4;
            colNo := ReadNum(p);
            while (p <= Length(s)) and (s[p] <> '列') do Inc(p);
            if p <= Length(s) then Inc(p);
          end;
          while (p <= Length(s)) and (s[p] in [':', ' ']) do Inc(p);
          head := Copy(s, p, Length(s));
          if head = '' then head := s;
        end;
        if lineNo > 0 then
        begin
          diag.Line := lineNo - 1;
          diag.Col := colNo;
          diag.Msg := head;
          SetLength(FDiags, Length(FDiags) + 1);
          FDiags[High(FDiags)] := diag;
        end;
      end;
    finally
      lines.Free;
    end;
  end;
  Invalidate;
end;

function TPascalEditor.ValidateLocalLint(out AReport: string): Boolean;
begin
  Result := LintPascalLocally(SourceText, AReport);
end;

function TPascalEditor.DiagIndexForLine(ALine: Integer): Integer;
var
  i: Integer;
begin
  for i := 0 to High(FDiags) do
    if FDiags[i].Line = ALine then Exit(i);
  Result := -1;
end;

function TPascalEditor.StateBeforeLine(ALine: Integer): Integer;
var
  lineNo: Integer;
  raw: UTF8String;
  i: Integer;
  st: Integer;
  inStr: Boolean;
begin
  st := 0; // 0 none, 1 brace comment, 2 paren comment
  for lineNo := 0 to ALine - 1 do
  begin
    raw := LineText(lineNo);
    inStr := False;
    i := 1;
    while i <= Length(raw) do
    begin
      if st = 1 then
      begin
        if raw[i] = '}' then st := 0;
        Inc(i);
        Continue;
      end;
      if st = 2 then
      begin
        if (raw[i] = '*') and (i < Length(raw)) and (raw[i + 1] = ')') then
        begin
          st := 0;
          Inc(i, 2);
        end
        else
          Inc(i);
        Continue;
      end;
      if inStr then
      begin
        if raw[i] = '''' then
        begin
          if (i < Length(raw)) and (raw[i + 1] = '''') then Inc(i, 2)
          else
          begin
            inStr := False;
            Inc(i);
          end;
        end
        else Inc(i);
        Continue;
      end;
      if (raw[i] = '/') and (i < Length(raw)) and (raw[i + 1] = '/') then
        Break
      else if raw[i] = '''' then
      begin
        inStr := True;
        Inc(i);
      end
      else if raw[i] = '{' then
      begin
        st := 1;
        Inc(i);
      end
      else if (raw[i] = '(') and (i < Length(raw)) and (raw[i + 1] = '*') then
      begin
        st := 2;
        Inc(i, 2);
      end
      else
        Inc(i);
    end;
  end;
  Result := st;
end;

function TPascalEditor.TokenizeLine(const ALine: UTF8String; var AState: Integer): TEditorTokenArray;
var
  P: TEditorPalette;
  i, start, n: Integer;
  c: Char;
  w, lw: string;
  token: TEditorToken;

  procedure Add(APos, ALen: Integer; AColor: TColor; AStyle: TFontStyles);
  begin
    if ALen <= 0 then Exit;
    SetLength(Result, Length(Result) + 1);
    token.StartPos := APos;
    token.LenBytes := ALen;
    token.Color := AColor;
    token.Style := AStyle;
    Result[High(Result)] := token;
  end;

  function ReadIdentAt(APos: Integer): string;
  var
    k: Integer;
  begin
    Result := '';
    k := APos;
    while (k <= Length(ALine)) and IsIdentChar2(ALine[k]) do
    begin
      Result := Result + ALine[k];
      Inc(k);
    end;
  end;

begin
  Result := nil;
  P := GetPal;
  if ALine = '' then
  begin
    AState := AState;
    Exit;
  end;
  i := 1;
  while i <= Length(ALine) do
  begin
    c := ALine[i];
    if AState = 1 then
    begin
      start := i;
      while (i <= Length(ALine)) and (ALine[i] <> '}') do Inc(i);
      if (i <= Length(ALine)) and (ALine[i] = '}') then
      begin
        Inc(i);
        AState := 0;
      end;
      Add(start, i - start, P.SynComment, [fsItalic]);
      Continue;
    end;
    if AState = 2 then
    begin
      start := i;
      while i <= Length(ALine) do
      begin
        if (ALine[i] = '*') and (i < Length(ALine)) and (ALine[i + 1] = ')') then
        begin
          Inc(i, 2);
          AState := 0;
          Break;
        end;
        Inc(i);
      end;
      Add(start, i - start, P.SynComment, [fsItalic]);
      Continue;
    end;
    if (c = '/') and (i < Length(ALine)) and (ALine[i + 1] = '/') then
    begin
      Add(i, Length(ALine) - i + 1, P.SynComment, [fsItalic]);
      Break;
    end;
    if (c = '{') then
    begin
      start := i;
      if (i < Length(ALine)) and (ALine[i + 1] = '$') then
      begin
        while (i <= Length(ALine)) and (ALine[i] <> '}') do Inc(i);
        if i <= Length(ALine) then Inc(i);
        Add(start, i - start, P.SynDirective, [fsItalic]);
      end
      else
      begin
        // Check the common single-line comment first.
        n := i + 1;
        while (n <= Length(ALine)) and (ALine[n] <> '}') do Inc(n);
        if n <= Length(ALine) then
        begin
          Inc(n);
          Add(start, n - start, P.SynComment, [fsItalic]);
          i := n;
        end
        else
        begin
          Add(start, Length(ALine) - start + 1, P.SynComment, [fsItalic]);
          AState := 1;
          Break;
        end;
      end;
      Continue;
    end;
    if (c = '(') and (i < Length(ALine)) and (ALine[i + 1] = '*') then
    begin
      start := i;
      n := i + 2;
      while (n < Length(ALine)) do
      begin
        if (ALine[n] = '*') and (ALine[n + 1] = ')') then
        begin
          Inc(n, 2);
          Add(start, n - start, P.SynComment, [fsItalic]);
          i := n;
          n := 0;
          Break;
        end;
        Inc(n);
      end;
      if n <> 0 then
      begin
        Add(start, Length(ALine) - start + 1, P.SynComment, [fsItalic]);
        AState := 2;
        Break;
      end;
      Continue;
    end;
    if c = '''' then
    begin
      start := i;
      Inc(i);
      while i <= Length(ALine) do
      begin
        if ALine[i] = '''' then
        begin
          if (i < Length(ALine)) and (ALine[i + 1] = '''') then Inc(i, 2)
          else
          begin
            Inc(i);
            Break;
          end;
        end
        else
          Inc(i);
      end;
      Add(start, i - start, P.SynString, []);
      Continue;
    end;
    if (c = '#') and (i < Length(ALine)) then
    begin
      start := i;
      Inc(i);
      if (i <= Length(ALine)) and (ALine[i] = '$') then Inc(i);
      while (i <= Length(ALine)) and (AlIne[i] in ['0'..'9', 'A'..'F', 'a'..'f']) do Inc(i);
      if i > start + 1 then
        Add(start, i - start, P.SynNumber, [])
      else
        Add(start, i - start, P.Text, []);
      Continue;
    end;
    if (c in ['0'..'9']) or ((c = '$') and (i < Length(ALine)) and (ALine[i + 1] in ['0'..'9', 'A'..'F', 'a'..'f'])) then
    begin
      start := i;
      if c = '$' then
      begin
        Inc(i);
        while (i <= Length(ALine)) and (ALine[i] in ['0'..'9', 'A'..'F', 'a'..'f']) do Inc(i);
      end
      else
      begin
        while (i <= Length(ALine)) and (ALine[i] in ['0'..'9']) do Inc(i);
        if (i < Length(ALine)) and (ALine[i] = '.') and (ALine[i + 1] in ['0'..'9']) then
        begin
          Inc(i);
          while (i <= Length(ALine)) and (ALine[i] in ['0'..'9']) do Inc(i);
        end;
      end;
      Add(start, i - start, P.SynNumber, []);
      Continue;
    end;
    if IsIdentStartChar(c) then
    begin
      start := i;
      w := ReadIdentAt(i);
      Inc(i, Length(w));
      lw := LowerCase(w);
      if IsPascalKeyword(lw) then
        Add(start, Length(w), P.SynKeyword, [fsBold])
      else if IsPascalTypeName(lw) then
        Add(start, Length(w), P.SynType, [])
      else if IsHostIdent(lw) then
        Add(start, Length(w), P.SynHost, [fsBold])
      else
        Add(start, Length(w), P.Text, []);
      Continue;
    end;
    // whitespace and operators: group default text until next special
    start := i;
    Inc(i);
    while (i <= Length(ALine)) and
      not ((ALine[i] = '/') and (i < Length(ALine)) and (ALine[i + 1] = '/')) and
      not (ALine[i] = '{') and not (ALine[i] = '''') and
      not ((ALine[i] = '(') and (i < Length(ALine)) and (ALine[i + 1] = '*')) and
      not IsIdentStartChar(ALine[i]) and not (ALine[i] in ['0'..'9']) and
      not (ALine[i] = '#') do
      Inc(i);
    Add(start, i - start, P.Text, []);
  end;
end;

procedure TPascalEditor.PaintLineTokens(ACanvas: TCanvas; const ATokens: TEditorTokenArray;
  const ALine: UTF8String; AX, AY: Integer);
var
  i, x: Integer;
  s: UTF8String;
begin
  x := AX;
  for i := 0 to High(ATokens) do
  begin
    s := Copy(ALine, ATokens[i].StartPos, ATokens[i].LenBytes);
    if s = '' then Continue;
    s := ExpandTabs(s);
    ACanvas.Font.Color := ATokens[i].Color;
    ACanvas.Font.Style := ATokens[i].Style;
    ACanvas.TextOut(x, AY, string(s));
    Inc(x, ACanvas.TextWidth(string(s)));
  end;
end;

procedure TPascalEditor.PaintCompletion(ACanvas: TCanvas);
var
  P: TEditorPalette;
  visibleRows, shown, itemIdx, rowY: Integer;
  lineStr, disp, kind, detail, countText: string;
  r: TRect;
  isSel: Boolean;
  xText, xKind, xDetail, detailMaxX, nameW, kindW: Integer;
  trackTop, trackBottom, trackH, thumbH, thumbY, maxFirst, firstClamped: Integer;
  footerTop: Integer;
begin
  if not FCompletionVisible or (FCompletionItems.Count = 0) then Exit;
  P := GetPal;
  ACanvas.Font.Assign(Font);
  ACanvas.Font.Height := -14;
  ACanvas.Font.Style := [];
  visibleRows := (FCompletionH - CompletionPad * 2 - CompletionFooterH) div CompletionRowH;
  if visibleRows < 1 then visibleRows := 1;
  // 轻量投影与圆角主体
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := P.BorderSoft;
  ACanvas.FillRect(Rect(FCompletionX + 3, FCompletionY + 3,
    FCompletionX + FCompletionW + 3, FCompletionY + FCompletionH + 3));
  DrawRoundedBox(ACanvas, Rect(FCompletionX, FCompletionY,
    FCompletionX + FCompletionW, FCompletionY + FCompletionH), 6, P.Surface, P.Border);
  // 行列表：中性底色，仅选中行使用浅色强调背景 + 左侧强调条
  itemIdx := FCompletionFirst;
  shown := 0;
  while (itemIdx < FCompletionItems.Count) and (shown < visibleRows) do
  begin
    rowY := FCompletionY + CompletionPad + shown * CompletionRowH;
    lineStr := FCompletionItems[itemIdx];
    disp := CandidateField(lineStr, 1);
    kind := CandidateField(lineStr, 2);
    detail := CandidateField(lineStr, 3);
    r := Rect(FCompletionX + 5, rowY, FCompletionX + FCompletionW - 6, rowY + CompletionRowH - 2);
    isSel := (itemIdx = FCompletionSelected);
    if isSel then
    begin
      DrawRoundedBox(ACanvas, r, 4, P.AccentSoft, P.AccentSoft);
      ACanvas.Brush.Style := bsSolid;
      ACanvas.Brush.Color := P.Accent;
      ACanvas.FillRect(Rect(r.Left + 3, r.Top + 5, r.Left + 6, r.Bottom - 5));
    end;
    // 右侧类型标签（统一弱化色，不再使用彩虹色条）
    ACanvas.Brush.Style := bsClear;
    ACanvas.Font.Assign(Font);
    ACanvas.Font.Height := -13;
    ACanvas.Font.Style := [];
    kindW := ACanvas.TextWidth(kind);
    xKind := r.Right - 10 - kindW;
    if xKind < r.Left + 120 then xKind := r.Left + 120;
    if kind <> '' then
    begin
      ACanvas.Font.Color := P.TextMuted;
      ACanvas.TextOut(xKind, rowY + 5, kind);
    end;
    // 名称：加粗主文字
    xText := r.Left + 12;
    ACanvas.Font.Height := -15;
    ACanvas.Font.Style := [fsBold];
    ACanvas.Font.Color := P.Text;
    ACanvas.Brush.Style := bsClear;
    ACanvas.TextOut(xText, rowY + 3, disp);
    nameW := ACanvas.TextWidth(disp);
    // 描述：弱化色，裁切在名称与类型标签之间
    ACanvas.Font.Height := -13;
    ACanvas.Font.Style := [];
    ACanvas.Font.Color := P.TextMuted;
    xDetail := xText + nameW + 10;
    detailMaxX := xKind - 10;
    if (detail <> '') and (xDetail < detailMaxX - 24) then
    begin
      ACanvas.Brush.Style := bsClear;
      ACanvas.ClipRect := Rect(xDetail, rowY, detailMaxX, rowY + CompletionRowH - 2);
      ACanvas.TextOut(xDetail, rowY + 5, detail);
      ACanvas.ClipRect := Rect(0, 0, ClientWidth, ClientHeight);
    end;
    Inc(itemIdx);
    Inc(shown);
  end;
  // 右侧滚动条
  if FCompletionItems.Count > visibleRows then
  begin
    trackTop := FCompletionY + CompletionPad + 2;
    trackBottom := FCompletionY + FCompletionH - CompletionFooterH - 4;
    trackH := trackBottom - trackTop;
    if trackH > 8 then
    begin
      thumbH := trackH * visibleRows div FCompletionItems.Count;
      if thumbH < 20 then thumbH := 20;
      if thumbH > trackH then thumbH := trackH;
      maxFirst := FCompletionItems.Count - visibleRows;
      if maxFirst < 1 then maxFirst := 1;
      if FCompletionFirst > maxFirst then firstClamped := maxFirst else firstClamped := FCompletionFirst;
      thumbY := trackTop + (trackH - thumbH) * firstClamped div maxFirst;
      ACanvas.Brush.Style := bsSolid;
      ACanvas.Brush.Color := P.BorderSoft;
      ACanvas.FillRect(Rect(FCompletionX + FCompletionW - 10, trackTop,
        FCompletionX + FCompletionW - 6, trackBottom));
      ACanvas.Brush.Color := P.TextMuted;
      ACanvas.FillRect(Rect(FCompletionX + FCompletionW - 10, thumbY,
        FCompletionX + FCompletionW - 6, thumbY + thumbH));
    end;
  end;
  // 底部操作提示栏
  footerTop := FCompletionY + FCompletionH - CompletionFooterH;
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := P.SurfaceAlt;
  ACanvas.FillRect(Rect(FCompletionX + 2, footerTop,
    FCompletionX + FCompletionW - 2, FCompletionY + FCompletionH - 2));
  ACanvas.Pen.Color := P.BorderSoft;
  ACanvas.Pen.Width := 1;
  ACanvas.MoveTo(FCompletionX + 2, footerTop);
  ACanvas.LineTo(FCompletionX + FCompletionW - 2, footerTop);
  ACanvas.Brush.Style := bsClear;
  ACanvas.Font.Assign(Font);
  ACanvas.Font.Height := -12;
  ACanvas.Font.Style := [];
  ACanvas.Font.Color := P.TextMuted;
  ACanvas.TextOut(FCompletionX + 12, footerTop + 5, '↑↓ 选择 · Enter 确认 · Esc 取消');
  countText := IntToStr(FCompletionItems.Count) + ' 项';
  ACanvas.TextOut(FCompletionX + FCompletionW - 12 - ACanvas.TextWidth(countText),
    footerTop + 5, countText);
  ACanvas.Brush.Style := bsSolid;
end;

procedure TPascalEditor.PaintSignature(ACanvas: TCanvas);
var
  P: TEditorPalette;
  r: TRect;
  oldStyle: TFontStyles;
  oldColor: TColor;
begin
  if not FSignatureVisible or (FSignatureText = '') then Exit;
  P := GetPal;
  r := Rect(GutterWidth, ClientHeight - 30, ClientWidth, ClientHeight);
  if r.Top < 0 then Exit;
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := P.SurfaceAlt;
  ACanvas.FillRect(r);
  ACanvas.Brush.Color := P.Accent;
  ACanvas.FillRect(Rect(r.Left, r.Top + 1, r.Left + 3, r.Bottom));
  ACanvas.Pen.Color := P.BorderSoft;
  ACanvas.Pen.Width := 1;
  ACanvas.MoveTo(r.Left, r.Top);
  ACanvas.LineTo(r.Right, r.Top);
  oldStyle := ACanvas.Font.Style;
  oldColor := ACanvas.Font.Color;
  ACanvas.Brush.Style := bsClear;
  ACanvas.Font.Height := -13;
  ACanvas.Font.Style := [];
  ACanvas.Font.Color := P.TextMuted;
  ACanvas.TextOut(r.Left + 12, r.Top + 7, '调用提示');
  ACanvas.Font.Height := -14;
  ACanvas.Font.Style := [];
  ACanvas.Font.Color := P.Text;
  ACanvas.ClipRect := Rect(r.Left + 78, r.Top, r.Right - 8, r.Bottom);
  ACanvas.TextOut(r.Left + 78, r.Top + 6, FSignatureText);
  ACanvas.ClipRect := Rect(0, 0, ClientWidth, ClientHeight);
  ACanvas.Font.Style := oldStyle;
  ACanvas.Font.Color := oldColor;
  ACanvas.Brush.Style := bsSolid;
end;

procedure TPascalEditor.PaintDiagnostics(ACanvas: TCanvas);
var
  i, lineNo, s, e, y, x1, x2, colBytes: Integer;
  raw: UTF8String;
  P: TEditorPalette;
begin
  if Length(FDiags) = 0 then Exit;
  P := GetPal;
  for i := 0 to High(FDiags) do
  begin
    lineNo := FDiags[i].Line;
    if (lineNo < FTopLine) or (lineNo >= FTopLine + (ClientHeight div FLineHeight) + 2) then Continue;
    y := 4 + (lineNo - FTopLine) * FLineHeight;
    // gutter marker
    ACanvas.Brush.Color := P.Danger;
    ACanvas.FillRect(Rect(4, y + 5, 10, y + 15));
    ACanvas.Font.Assign(Font);
    ACanvas.Font.Height := -13;
    ACanvas.Font.Style := [fsBold];
    ACanvas.Font.Color := P.OnAccent;
    ACanvas.TextOut(5, y + 3, '!');
    ACanvas.Font.Style := [];
    raw := LineText(lineNo);
    LineRange(lineNo, s, e);
    if FDiags[i].Col > 0 then
    begin
      colBytes := FDiags[i].Col - 1;
      x1 := GutterWidth + 8 - FScrollX + PrefixPixelWidth(raw, colBytes);
      x2 := x1 + Canvas.TextWidth('----');
    end
    else
    begin
      x1 := GutterWidth + 8 - FScrollX;
      x2 := GutterWidth + 8 - FScrollX + PrefixPixelWidth(raw, Length(raw));
      if x2 <= x1 then x2 := x1 + 40;
    end;
    if x1 < GutterWidth then x1 := GutterWidth;
    if x2 > ClientWidth - 2 then x2 := ClientWidth - 2;
    if x2 > x1 then
    begin
      ACanvas.Pen.Color := P.SynError;
      ACanvas.Pen.Width := 1;
      ACanvas.MoveTo(x1, y + FLineHeight - 2);
      ACanvas.LineTo(x2, y + FLineHeight - 2);
    end;
  end;
end;

procedure TPascalEditor.PaintScrollbar(ACanvas: TCanvas);
var
  P: TEditorPalette;
  total, visible, trackTop, trackH, thumbH, thumbTop: Integer;
begin
  P := GetPal;
  total := GetLineCount;
  visible := ClientHeight div FLineHeight;
  if visible < 1 then visible := 1;
  if total <= visible then Exit;
  trackTop := 4;
  trackH := ClientHeight - 8;
  thumbH := (trackH * visible) div total;
  if thumbH < 24 then thumbH := 24;
  thumbTop := trackTop + ((trackH - thumbH) * FTopLine) div Max(1, total - visible);
  ACanvas.Brush.Color := P.Border;
  ACanvas.FillRect(Rect(ClientWidth - 5, thumbTop, ClientWidth - 1, thumbTop + thumbH));
end;

procedure TPascalEditor.Paint;
var
  P: TEditorPalette;
  i, lineNo, visibleLines, y, textX, gutterW: Integer;
  state, colStart, colEnd, selS, selE, lineStart, lineEnd: Integer;
  raw, selPart: UTF8String;
  tokens: TEditorTokenArray;
  sx1, sx2: Integer;
  diagIdx: Integer;
  oldFont: TFont;
  caretLine, caretCol, caretX, caretY: Integer;
begin
  if FPainting then Exit;
  FPainting := True;
  try
    P := GetPal;
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := P.EditorBg;
    Canvas.FillRect(ClientRect);
    Canvas.Font.Assign(Font);
    Canvas.Font.Style := [];
    UpdateMetrics;
    gutterW := GutterWidth;
    // gutter background
    Canvas.Brush.Color := P.EditorGutterBg;
    Canvas.FillRect(Rect(0, 0, gutterW, ClientHeight));
    Canvas.Pen.Color := P.BorderSoft;
    Canvas.Pen.Width := 1;
    Canvas.MoveTo(gutterW - 1, 0);
    Canvas.LineTo(gutterW - 1, ClientHeight);

    PosToLineCol(FCaretPos, caretLine, caretCol);
    visibleLines := (ClientHeight + FLineHeight - 1) div FLineHeight + 1;
    state := StateBeforeLine(FTopLine);
    lineNo := FTopLine;
    y := 4;
    while (lineNo < GetLineCount) and (lineNo < FTopLine + visibleLines) do
    begin
      raw := LineText(lineNo);
      // current line highlight
      if (lineNo = caretLine) and Focused then
      begin
        Canvas.Brush.Color := P.EditorLine;
        Canvas.FillRect(Rect(gutterW, y, ClientWidth, y + FLineHeight));
      end;
      // selection
      if HasSelection then
      begin
        LineRange(lineNo, lineStart, lineEnd);
        selS := SelStartPos;
        selE := SelEndPos;
        colStart := selS - lineStart;
        if colStart < 0 then colStart := 0;
        colEnd := selE - lineStart;
        if colEnd > lineEnd - lineStart then colEnd := lineEnd - lineStart;
        if (LineStartPos(lineNo) >= selS - 1) and (LineStartPos(lineNo) <= selE) then
        begin
          sx1 := gutterW + 8 - FScrollX + PrefixPixelWidth(raw, colStart);
          sx2 := gutterW + 8 - FScrollX + PrefixPixelWidth(raw, colEnd);
          if (colEnd >= Length(raw)) and (selE > lineEnd) then sx2 := ClientWidth;
          if sx1 < gutterW then sx1 := gutterW;
          if sx2 > ClientWidth then sx2 := ClientWidth;
          if sx2 > sx1 then
          begin
            Canvas.Brush.Color := P.AccentSoft;
            Canvas.FillRect(Rect(sx1, y, sx2, y + FLineHeight));
          end;
        end;
      end;
      // line number
      Canvas.Font.Assign(Font);
      Canvas.Font.Height := -13;
      Canvas.Font.Style := [];
      if lineNo = caretLine then
      begin
        Canvas.Font.Style := [fsBold];
        Canvas.Font.Color := P.Accent;
      end
      else
        Canvas.Font.Color := P.TextMuted;
      Canvas.TextOut(gutterW - 10 - Canvas.TextWidth(IntToStr(lineNo + 1)), y + 1, IntToStr(lineNo + 1));
      // diagnostic gutter marker is drawn later on top
      // tokens
      Canvas.ClipRect := Rect(gutterW, 0, ClientWidth - 4, ClientHeight);
      if raw <> '' then
      begin
        tokens := TokenizeLine(raw, state);
        PaintLineTokens(Canvas, tokens, raw, gutterW + 8 - FScrollX, y + 1);
      end;
      Canvas.ClipRect := Rect(0, 0, ClientWidth, ClientHeight);
      Inc(lineNo);
      Inc(y, FLineHeight);
    end;

    PaintDiagnostics(Canvas);

    // caret
    if Focused and not FReadOnly or (Focused and FReadOnly) then
    begin
      lineStart := LineStartPos(caretLine);
      raw := LineText(caretLine);
      caretX := gutterW + 8 - FScrollX + PrefixPixelWidth(raw, caretCol);
      caretY := 4 + (caretLine - FTopLine) * FLineHeight;
      if (caretY >= 0) and (caretY < ClientHeight) and (caretX >= gutterW) then
      begin
        Canvas.Pen.Color := P.Accent;
        Canvas.Pen.Width := 2;
        Canvas.MoveTo(caretX, caretY + 1);
        Canvas.LineTo(caretX, caretY + FLineHeight - 1);
        Canvas.Pen.Width := 1;
      end;
    end;

    PaintScrollbar(Canvas);

    Canvas.Font.Assign(Font);
    Canvas.Font.Height := -13;
    PaintSignature(Canvas);
    PaintCompletion(Canvas);

    // focus border
    if Focused then
    begin
      Canvas.Pen.Color := P.Accent;
      Canvas.Pen.Width := 1;
      Canvas.Brush.Style := bsClear;
      Canvas.Rectangle(0, 0, ClientWidth, ClientHeight);
      Canvas.Brush.Style := bsSolid;
    end;
  finally
    FPainting := False;
  end;
end;

function TPascalEditor.CandidateField(const ALine: string; AIndex: Integer): string;
var
  i, p, start: Integer;
begin
  Result := '';
  p := 1;
  for i := 0 to AIndex do
  begin
    start := p;
    while (p <= Length(ALine)) and (ALine[p] <> #9) do Inc(p);
    if i = AIndex then
    begin
      Result := Copy(ALine, start, p - start);
      Exit;
    end;
    if p <= Length(ALine) then Inc(p);
  end;
end;

function TPascalEditor.KindColor(const AKind: string): TColor;
var
  P: TEditorPalette;
begin
  P := GetPal;
  if (AKind = '关键字') then Result := P.SynKeyword
  else if (AKind = '类型') then Result := P.SynType
  else if (AKind = '函数') or (AKind = '方法') then Result := P.SynHost
  else if (AKind = '属性') or (AKind = '常量') then Result := P.Purple
  else if (AKind = '数值') then Result := RGBColor(234, 88, 12)
  else if (AKind = '任务') then Result := RGBColor(13, 148, 136)
  else if (AKind = '脚本库') then Result := RGBColor(79, 70, 229)
  else if (AKind = '单元') then Result := P.SynDirective
  else Result := P.Accent;
end;

procedure TPascalEditor.AddCandidate(AList: TStringList; const AInsert, ADisplay,
  AKind, ADetail: string);
begin
  if AList = nil then Exit;
  AList.Add(AInsert + #9 + ADisplay + #9 + AKind + #9 + ADetail);
end;

procedure TPascalEditor.AddGeneralCandidates(AList: TStringList);
const
  Keywords: array[0..27] of string = (
    'begin', 'end', 'if', 'then', 'else', 'case', 'of', 'for', 'to', 'downto',
    'while', 'do', 'repeat', 'until', 'try', 'except', 'finally', 'raise',
    'var', 'const', 'procedure', 'function', 'uses', 'unit', 'interface',
    'implementation', 'and', 'or'
  );
  Types: array[0..14] of string = (
    'Integer', 'Boolean', 'String', 'Double', 'Single', 'Variant', 'TObject',
    'TStringList', 'TNumberModule', 'TTaskBase', 'TContextEngineNode',
    'TContextEngineNodeBase', 'TContextEngineInteractiveNode',
    'TContextEngineNodeRoot', 'TTaskForTimeClock'
  );
  Builtins: array[0..29] of string = (
    'Length', 'Copy', 'Pos', 'Delete', 'Insert', 'Trim', 'LowerCase', 'UpperCase',
    'IntToStr', 'StrToInt', 'StrToIntDef', 'FloatToStr', 'StrToFloat', 'Format',
    'Inc', 'Dec', 'Ord', 'Chr', 'Round', 'Trunc', 'Abs', 'Sqr', 'Sqrt', 'Min',
    'Max', 'Assigned', 'Now', 'Date', 'Time', 'FormatDateTime'
  );
  Hosts: array[0..17] of string = (
    'HostGame', 'SelfObject', 'UVGet', 'UVSet', 'NMVarToStr', 'DeleteFirstStr',
    'RandomRange', 'IncMilliSecond', 'LongDateToStr', 'LongTimeToStr',
    'StrToLongDateTime', 'DateYearOf', 'DateMonthOf', 'DateDayOf', 'TimeHourOf',
    'TimeMinuteOf', 'TimeSecondOf', 'TimeMilliSecondOf'
  );
  Units: array[0..5] of string = (
    'System', 'CoreClasses', 'DataFrameEngine', 'Bytecode', 'ContextEngine', 'Game'
  );
var
  i: Integer;
begin
  for i := 0 to High(Keywords) do
    AddCandidate(AList, Keywords[i], Keywords[i], '关键字', 'Pascal 关键字');
  for i := 0 to High(Types) do
    AddCandidate(AList, Types[i], Types[i], '类型', 'Pascal / 对话引擎类型');
  for i := 0 to High(Builtins) do
    AddCandidate(AList, Builtins[i], Builtins[i], '函数', '内置函数');
  for i := 0 to High(Hosts) do
    AddCandidate(AList, Hosts[i], Hosts[i], '函数', '宿主函数');
  for i := 0 to High(Units) do
    AddCandidate(AList, Units[i], Units[i], '单元', '旧版脚本 uses 单元');
  for i := 0 to FProjectSymbols.Count - 1 do
  begin
    AddCandidate(AList, CandidateField(FProjectSymbols[i], 0),
      CandidateField(FProjectSymbols[i], 0),
      CandidateField(FProjectSymbols[i], 1),
      CandidateField(FProjectSymbols[i], 2));
  end;
end;

procedure TPascalEditor.AddMemberCandidates(AList: TStringList; const AQualifier: string);
var
  q, low: string;
  i: Integer;
  n, k, d: string;
begin
  q := LowerCase(Trim(AQualifier));
  low := q;
  if (low = 'game') then
  begin
    AddCandidate(AList, 'InterfaceEngine', 'InterfaceEngine', '属性', '旧版写法：游戏引擎对象');
    AddCandidate(AList, 'Engine', 'Engine', '属性', '游戏引擎对象');
    AddCandidate(AList, 'NM', 'NM', '方法', '按名称取得数值模块：NM(''名称'')');
    AddCandidate(AList, 'Task', 'Task', '方法', '按名称取得任务：Task(''名称'')');
    AddCandidate(AList, 'Node', 'Node', '方法', '按符号取得节点：Node(''符号'')');
    for i := 0 to FProjectSymbols.Count - 1 do
    begin
      n := CandidateField(FProjectSymbols[i], 0);
      k := CandidateField(FProjectSymbols[i], 1);
      d := CandidateField(FProjectSymbols[i], 2);
      if k = '数值' then
        AddCandidate(AList, n, n, '数值', d)
      else if k = '任务' then
        AddCandidate(AList, n, n, '任务', d)
      else
        AddCandidate(AList, n, n, k, d);
    end;
    Exit;
  end;
  if (low = 'game.interfaceengine') or (low = 'game.engine') or
     (low = 'interfaceengine') or (low = 'engine') then
  begin
    AddCandidate(AList, 'PostTextInfo', 'PostTextInfo', '方法', 'PostTextInfo(文本)：输出普通文本信息');
    AddCandidate(AList, 'PostObjectTextInfo', 'PostObjectTextInfo', '方法', 'PostObjectTextInfo(对象, 文本)：输出对象信息');
    AddCandidate(AList, 'PostHighlightText', 'PostHighlightText', '方法', 'PostHighlightText(文本, 高亮, 颜色, 是否粗体, 数值, 标记)');
    AddCandidate(AList, 'NodeJump', 'NodeJump', '方法', 'NodeJump(节点路径)：跳转到节点');
    AddCandidate(AList, 'PopupJump', 'PopupJump', '方法', 'PopupJump(节点路径)：弹窗跳转');
    AddCandidate(AList, 'OpenNumber', 'OpenNumber', '方法', 'OpenNumber(数值模块 [, 是否显示])：打开数值面板');
    AddCandidate(AList, 'CloseNumber', 'CloseNumber', '方法', 'CloseNumber(数值模块)：关闭数值面板');
    AddCandidate(AList, 'ShowTask', 'ShowTask', '方法', 'ShowTask(任务)：显示任务');
    AddCandidate(AList, 'Click', 'Click', '方法', 'Click(节点)：触发节点点击');
    AddCandidate(AList, 'Update', 'Update', '方法', 'Update()：刷新引擎界面');
    AddCandidate(AList, 'Clear', 'Clear', '方法', 'Clear()：清空界面');
    AddCandidate(AList, 'Quit', 'Quit', '方法', 'Quit()：结束运行');
    AddCandidate(AList, 'NumberByIndex', 'NumberByIndex', '方法', 'NumberByIndex(索引)：按索引取得数值模块');
    AddCandidate(AList, 'RootNode', 'RootNode', '属性', '根节点对象');
    AddCandidate(AList, 'Interactive', 'Interactive', '属性', '当前交互节点');
    AddCandidate(AList, 'InteractiveText', 'InteractiveText', '属性', '当前交互正文');
    AddCandidate(AList, 'Task', 'Task', '属性', '当前任务对象');
    AddCandidate(AList, 'CurrentTask', 'CurrentTask', '属性', '当前显示的任务');
    AddCandidate(AList, 'PopupBack', 'PopupBack', '属性', '弹窗返回节点');
    AddCandidate(AList, 'NumberCount', 'NumberCount', '属性', '数值模块数量');
    AddCandidate(AList, 'GameSpeed', 'GameSpeed', '属性', '游戏速度倍率');
    AddCandidate(AList, 'NumberIsOpen', 'NumberIsOpen', '方法', 'NumberIsOpen(数值模块)：数值面板是否打开');
    AddCandidate(AList, 'NodeIsActive', 'NodeIsActive', '方法', 'NodeIsActive(节点)：节点是否为当前活动节点');
    AddCandidate(AList, 'CloseAllNumber', 'CloseAllNumber', '方法', 'CloseAllNumber()：关闭全部数值面板');
    AddCandidate(AList, 'DisableSaveState', 'DisableSaveState', '方法', 'DisableSaveState()：禁止存档');
    AddCandidate(AList, 'EnabledSaveState', 'EnabledSaveState', '方法', 'EnabledSaveState()：允许存档');
    Exit;
  end;
  if (low = 'node') or (low = 'rootnode') or (low = 'currenttask') then
  begin
    if low = 'node' then
    begin
      AddCandidate(AList, 'Text', 'Text', '属性', '节点显示文本');
      AddCandidate(AList, 'Path', 'Path', '属性', '节点路径');
      AddCandidate(AList, 'OriginText', 'OriginText', '属性', '交互正文列表（TStringList）');
      AddCandidate(AList, 'Visible', 'Visible', '属性', '是否可见');
      AddCandidate(AList, 'Detail', 'Detail', '属性', '节点详情文本');
      AddCandidate(AList, 'ActiveOriginTextIndex', 'ActiveOriginTextIndex', '属性', '当前正文索引');
      AddCandidate(AList, 'JumpInteractiveNode', 'JumpInteractiveNode', '属性', '跳转目标路径');
      AddCandidate(AList, 'ActivePlanIndex', 'ActivePlanIndex', '属性', '当前计划表索引');
      AddCandidate(AList, 'PlanJumpTable', 'PlanJumpTable', '属性', '计划跳转表');
      AddCandidate(AList, 'UserVariants', 'UserVariants', '属性', '自定义变体字典');
      AddCandidate(AList, 'FromPath', 'FromPath', '方法', 'FromPath(路径)：从路径取得节点');
      AddCandidate(AList, 'GetOwnerInteractiveNode', 'GetOwnerInteractiveNode', '方法', 'GetOwnerInteractiveNode()：取得所属交互节点');
    end;
    Exit;
  end;
  if (low = 'task') then
  begin
    AddCandidate(AList, 'Open', 'Open', '方法', 'Open()：打开任务');
    AddCandidate(AList, 'Close', 'Close', '方法', 'Close()：关闭任务');
    AddCandidate(AList, 'Finish', 'Finish', '方法', 'Finish()：完成任务');
    AddCandidate(AList, 'UnFinish', 'UnFinish', '方法', 'UnFinish()：取消完成');
    AddCandidate(AList, 'ResetProgressState', 'ResetProgressState', '方法', 'ResetProgressState()：重置进度状态');
    AddCandidate(AList, 'IsOpened', 'IsOpened', '属性', '任务是否已打开');
    AddCandidate(AList, 'IsFinished', 'IsFinished', '属性', '任务是否已完成');
    AddCandidate(AList, 'IsClose', 'IsClose', '属性', '任务是否已关闭');
    AddCandidate(AList, 'Name', 'Name', '属性', '任务符号名');
    AddCandidate(AList, 'Text', 'Text', '属性', '任务显示文本');
    AddCandidate(AList, 'StateInformation', 'StateInformation', '属性', '任务状态文字');
    AddCandidate(AList, 'TriggerCycle', 'TriggerCycle', '属性', '计时周期（秒）');
    AddCandidate(AList, 'EnabledTimer', 'EnabledTimer', '属性', '是否启用计时');
    AddCandidate(AList, 'Silence', 'Silence', '属性', '是否静默');
    AddCandidate(AList, 'ID', 'ID', '属性', '任务编号');
    Exit;
  end;
  if (low = 'nm') or (low = 'numbermodule') then
  begin
    AddCandidate(AList, 'CurrentValue', 'CurrentValue', '属性', '当前值（Variant）');
    AddCandidate(AList, 'OriginValue', 'OriginValue', '属性', '初始值（Variant）');
    AddCandidate(AList, 'CurrentAsInteger', 'CurrentAsInteger', '属性', '当前值（整数）');
    AddCandidate(AList, 'CurrentAsDouble', 'CurrentAsDouble', '属性', '当前值（双精度浮点）');
    AddCandidate(AList, 'CurrentAsSingle', 'CurrentAsSingle', '属性', '当前值（单精度浮点）');
    AddCandidate(AList, 'CurrentAsString', 'CurrentAsString', '属性', '当前值（文本）');
    AddCandidate(AList, 'CurrentAsBool', 'CurrentAsBool', '属性', '当前值（布尔）');
    AddCandidate(AList, 'OriginAsInteger', 'OriginAsInteger', '属性', '初始值（整数）');
    AddCandidate(AList, 'OriginAsDouble', 'OriginAsDouble', '属性', '初始值（双精度浮点）');
    AddCandidate(AList, 'OriginAsBool', 'OriginAsBool', '属性', '初始值（布尔）');
    AddCandidate(AList, 'Name', 'Name', '属性', '显示名称');
    AddCandidate(AList, 'SymbolName', 'SymbolName', '属性', '符号名称');
    AddCandidate(AList, 'Description', 'Description', '属性', '说明');
    AddCandidate(AList, 'DetailDescription', 'DetailDescription', '属性', '详细说明');
    AddCandidate(AList, 'UpdateValue', 'UpdateValue', '方法', 'UpdateValue()：刷新数值');
    AddCandidate(AList, 'DoClick', 'DoClick', '方法', 'DoClick()：触发数值点击');
    Exit;
  end;
  AddGeneralCandidates(AList);
end;

procedure TPascalEditor.CollectCandidates(AQualifier: string);
begin
  FAllCandidates.Clear;
  if AQualifier <> '' then
    AddMemberCandidates(FAllCandidates, AQualifier)
  else
    AddGeneralCandidates(FAllCandidates);
end;

function TPascalEditor.CurrentWordPrefix(out AWordStart: Integer): string;
var
  p: Integer;
begin
  p := FCaretPos - 1;
  while (p >= 1) and IsIdentChar2(FText[p]) do Dec(p);
  AWordStart := p + 1;
  Result := Copy(string(FText), AWordStart, FCaretPos - AWordStart);
end;

function TPascalEditor.QualifierBefore(const ADotPos: Integer): string;
var
  p, wordStart, wordEnd: Integer;
  parts: TStringList;
  w: string;
begin
  Result := '';
  if ADotPos <= 1 then Exit;
  parts := TStringList.Create;
  try
    p := ADotPos - 1;
    while p >= 1 do
    begin
      while (p >= 1) and (FText[p] in [' ', #9]) do Dec(p);
      wordEnd := p;
      while (p >= 1) and IsIdentChar2(FText[p]) do Dec(p);
      wordStart := p + 1;
      if wordEnd < wordStart then Break;
      w := Copy(string(FText), wordStart, wordEnd - wordStart + 1);
      parts.Insert(0, w);
      while (p >= 1) and (FText[p] in [' ', #9]) do Dec(p);
      if (p >= 1) and (FText[p] = '.') then
        Dec(p)
      else
        Break;
    end;
    for p := 0 to parts.Count - 1 do
    begin
      if Result <> '' then Result := Result + '.';
      Result := Result + parts[p];
    end;
  finally
    parts.Free;
  end;
end;

procedure TPascalEditor.ApplyCompletionFilter;
var
  prefix, lowPrefix, lineStr, ins: string;
  i, rows: Integer;
begin
  prefix := Copy(string(FText), FCompletionPrefixStart, FCaretPos - FCompletionPrefixStart);
  lowPrefix := LowerCase(prefix);
  FCompletionItems.Clear;
  for i := 0 to FAllCandidates.Count - 1 do
  begin
    lineStr := FAllCandidates[i];
    ins := CandidateField(lineStr, 0);
    if (lowPrefix = '') or (Copy(LowerCase(ins), 1, Length(lowPrefix)) = lowPrefix) then
      FCompletionItems.Add(lineStr);
  end;
  if FCompletionItems.Count = 0 then
  begin
    FCompletionVisible := False;
    Exit;
  end;
  FCompletionSelected := 0;
  FCompletionFirst := 0;
  FCompletionW := 460;
  if FCompletionW > ClientWidth - 10 then FCompletionW := ClientWidth - 10;
  if FCompletionW < 240 then FCompletionW := 240;
  if FCompletionItems.Count > CompletionMaxRows then
    rows := CompletionMaxRows
  else
    rows := FCompletionItems.Count;
  FCompletionH := rows * CompletionRowH + CompletionPad * 2 + CompletionFooterH;
  if FCompletionH > ClientHeight - 20 then FCompletionH := ClientHeight - 20;
  FCompletionVisible := True;
  EnsureCompletionVisible;
  Invalidate;
end;

procedure TPascalEditor.EnsureCompletionVisible;
var
  cx, cy: Integer;
begin
  if not FCompletionVisible then Exit;
  CaretPixelPos(cx, cy);
  FCompletionX := cx;
  if FCompletionX + FCompletionW > ClientWidth - 4 then
    FCompletionX := ClientWidth - FCompletionW - 4;
  if FCompletionX < 4 then FCompletionX := 4;
  FCompletionY := cy + FLineHeight + 2;
  if FCompletionY + FCompletionH > ClientHeight - 4 then
    FCompletionY := cy - FCompletionH - 2;
  if FCompletionY < 4 then FCompletionY := 4;
end;

procedure TPascalEditor.TriggerMemberCompletion;
var
  q: string;
begin
  q := QualifierBefore(FCaretPos - 1);
  FCompletionPrefixStart := FCaretPos;
  CollectCandidates(q);
  ApplyCompletionFilter;
end;

procedure TPascalEditor.ShowCompletion(AMember: Boolean);
var
  wordStart: Integer;
  prefix, q: string;
begin
  if FReadOnly then Exit;
  HideSignature;
  if (FCaretPos > 1) and (FText[FCaretPos - 1] = '.') then
  begin
    TriggerMemberCompletion;
    Exit;
  end;
  if AMember then
  begin
    TriggerMemberCompletion;
    Exit;
  end;
  prefix := CurrentWordPrefix(wordStart);
  FCompletionPrefixStart := wordStart;
  q := '';
  // If the word is after a dot (e.g. user typed Game.NM and pressed Ctrl+Space)
  if wordStart > 1 then
  begin
    if (wordStart > 1) and (FText[wordStart - 1] = '.') then
      q := QualifierBefore(wordStart - 1);
  end;
  if q <> '' then
    CollectCandidates(q)
  else
    CollectCandidates('');
  ApplyCompletionFilter;
  if prefix = '' then ;
end;

function TPascalEditor.SignatureForIdent(const AIdent, AQualifier: string): string;
var
  id, q: string;
begin
  id := LowerCase(Trim(AIdent));
  q := LowerCase(Trim(AQualifier));
  if id = 'max' then Result := 'Max(a, b) : Integer/Variant — 返回 a 和 b 中较大的值'
  else if id = 'min' then Result := 'Min(a, b) : Integer/Variant — 返回 a 和 b 中较小的值'
  else if id = 'format' then Result := 'Format(格式字符串, 参数数组) : String — 按格式生成字符串'
  else if id = 'copy' then Result := 'Copy(源字符串, 起始位置, 长度) : String — 截取子串'
  else if id = 'pos' then Result := 'Pos(子串, 源字符串) : Integer — 返回子串首次出现位置'
  else if id = 'strtointdef' then Result := 'StrToIntDef(文本, 默认值) : Integer — 文本转整数，失败返回默认值'
  else if id = 'assigned' then Result := 'Assigned(对象/指针) : Boolean — 判断对象或指针是否已分配'
  else if id = 'hostgame' then Result := 'HostGame() : TContextGameHost — 获取当前对话引擎宿主对象'
  else if id = 'selfobject' then Result := 'SelfObject() : TObject — 获取当前脚本宿主对象（节点/任务/数值）'
  else if id = 'uvget' then Result := 'UVGet(对象, 键名) : Variant — 读取对象自定义变量'
  else if id = 'uvset' then Result := 'UVSet(对象, 键名, 值) — 写入对象自定义变量'
  else if id = 'randomrange' then Result := 'RandomRange(最小值, 最大值) : Integer — 生成区间随机整数'
  else if id = 'nmvartostr' then Result := 'NMVarToStr(值) : String — 数值变体转文本'
  else if id = 'posttextinfo' then Result := 'PostTextInfo(文本 : String) — 输出文本信息'
  else if id = 'postobjecttextinfo' then Result := 'PostObjectTextInfo(对象, 文本 : String) — 输出对象关联文本'
  else if id = 'showtask' then Result := 'ShowTask(任务 : TTaskBase) — 显示任务'
  else if id = 'nodejump' then Result := 'NodeJump(节点路径 : String) — 跳转到指定上下文节点'
  else if id = 'popupjump' then Result := 'PopupJump(节点路径 : String) — 弹窗跳转到指定节点'
  else if id = 'opennumber' then Result := 'OpenNumber(数值模块 [, 是否显示 : Boolean]) — 打开数值面板'
  else if id = 'closenumber' then Result := 'CloseNumber(数值模块) — 关闭数值面板'
  else if id = 'click' then Result := 'Click(节点) — 触发节点点击'
  else if id = 'frompath' then Result := 'FromPath(节点路径 : String) : TContextEngineNode — 按路径查找节点'
  else if id = 'finish' then Result := 'Finish() — 将任务标记为完成'
  else if id = 'unfinish' then Result := 'UnFinish() — 取消任务完成状态'
  else if id = 'open' then Result := 'Open() — 打开任务'
  else if id = 'close' then Result := 'Close() — 关闭任务'
  else if id = 'doClick' then Result := 'DoClick() : Boolean — 触发数值模块点击'
  else if id = 'updatevalue' then Result := 'UpdateValue() — 刷新数值模块当前值'
  else if id = 'nm' then Result := 'NM(名称 : String) : TNumberModule — 按符号名取得数值模块'
  else if id = 'task' then Result := 'Task(名称 : String) : TTaskBase — 按符号名取得任务'
  else if id = 'node' then Result := 'Node(符号 : String) : TContextEngineNode — 按符号取得上下文节点'
  else if id = 'update' then Result := 'Update() — 刷新对话引擎状态'
  else if id = 'clear' then Result := 'Clear() — 清空当前界面'
  else if id = 'quit' then Result := 'Quit() — 结束运行'
  else
    Result := AIdent + '(...) — 暂无内置参数签名';
  if q = '' then ;
end;

procedure TPascalEditor.TriggerSignatureForCurrentCall;
var
  p, wordEnd, wordStart, dotPos: Integer;
  ident, q: string;
begin
  // FCaretPos is just after '('.
  if (FCaretPos < 2) or (FText[FCaretPos - 1] <> '(') then
  begin
    HideSignature;
    Exit;
  end;
  p := FCaretPos - 2;
  while (p >= 1) and (FText[p] in [' ', #9]) do Dec(p);
  wordEnd := p;
  while (p >= 1) and IsIdentChar2(FText[p]) do Dec(p);
  wordStart := p + 1;
  if wordEnd < wordStart then
  begin
    HideSignature;
    Exit;
  end;
  ident := Copy(string(FText), wordStart, wordEnd - wordStart + 1);
  q := '';
  dotPos := p;
  while (dotPos >= 1) and (FText[dotPos] in [' ', #9]) do Dec(dotPos);
  if (dotPos >= 1) and (FText[dotPos] = '.') then
    q := QualifierBefore(dotPos);
  FSignatureText := SignatureForIdent(ident, q);
  FSignatureVisible := True;
  Invalidate;
end;

procedure TPascalEditor.ShowSignatureForCurrentCall;
begin
  TriggerSignatureForCurrentCall;
end;

procedure TPascalEditor.AcceptCompletion;
var
  ins: string;
  oldLen: Integer;
begin
  if not FCompletionVisible or (FCompletionSelected < 0) or
     (FCompletionSelected >= FCompletionItems.Count) then Exit;
  ins := CandidateField(FCompletionItems[FCompletionSelected], 0);
  oldLen := FCaretPos - FCompletionPrefixStart;
  if oldLen < 0 then oldLen := 0;
  Delete(FText, FCompletionPrefixStart, oldLen);
  FCaretPos := FCompletionPrefixStart;
  FAnchorPos := FCaretPos;
  InsertRaw(UTF8String(ins), False);
  FCompletionVisible := False;
  FCompletionItems.Clear;
  FAllCandidates.Clear;
  if Length(ins) > 0 then ;
  if (Length(ins) > 0) and (ins[Length(ins)] = '(') then
    TriggerSignatureForCurrentCall
  else
    HideSignature;
  Invalidate;
end;

procedure TPascalEditor.MoveCompletionSelection(ADelta: Integer);
var
  visibleRows: Integer;
begin
  if not FCompletionVisible or (FCompletionItems.Count = 0) then Exit;
  visibleRows := (FCompletionH - CompletionPad * 2 - CompletionFooterH) div CompletionRowH;
  if visibleRows < 1 then visibleRows := 1;
  FCompletionSelected := FCompletionSelected + ADelta;
  if FCompletionSelected < 0 then FCompletionSelected := 0;
  if FCompletionSelected >= FCompletionItems.Count then FCompletionSelected := FCompletionItems.Count - 1;
  if FCompletionSelected < FCompletionFirst then FCompletionFirst := FCompletionSelected;
  if FCompletionSelected >= FCompletionFirst + visibleRows then
    FCompletionFirst := FCompletionSelected - visibleRows + 1;
  Invalidate;
end;

procedure TPascalEditor.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if FCompletionVisible then
  begin
    if Key = VK_DOWN then begin MoveCompletionSelection(1); Key := 0; Exit; end;
    if Key = VK_UP then begin MoveCompletionSelection(-1); Key := 0; Exit; end;
    if Key = VK_PRIOR then begin MoveCompletionSelection(-10); Key := 0; Exit; end;
    if Key = VK_NEXT then begin MoveCompletionSelection(10); Key := 0; Exit; end;
    if (Key = VK_RETURN) or (Key = VK_TAB) then
    begin
      AcceptCompletion;
      Key := 0;
      Exit;
    end;
    if Key = VK_ESCAPE then
    begin
      HideCompletion;
      Key := 0;
      Exit;
    end;
  end;

  if (Key = 32) and (ssCtrl in Shift) then
  begin
    ShowCompletion(False);
    Key := 0;
    Exit;
  end;
  if ssCtrl in Shift then
  begin
    case Key of
      Ord('A'):
        begin
          FAnchorPos := 1;
          FCaretPos := Length(FText) + 1;
          HideCompletion;
          Invalidate;
          Key := 0;
          Exit;
        end;
      Ord('C'):
        begin
          if HasSelection then
            Clipboard.AsText := Copy(string(FText), SelStartPos, SelEndPos - SelStartPos)
          else if FCaretPos > 1 then
            Clipboard.AsText := Copy(string(FText), FCaretPos - 1, 1);
          Key := 0;
          Exit;
        end;
      Ord('X'):
        begin
          if not FReadOnly and HasSelection then
          begin
            Clipboard.AsText := Copy(string(FText), SelStartPos, SelEndPos - SelStartPos);
            DeleteSelection;
            DoChanged;
            DoCaretChanged;
          end;
          Key := 0;
          Exit;
        end;
      Ord('V'):
        begin
          if not FReadOnly then
            InsertRaw(UTF8String(Clipboard.AsText), False);
          Key := 0;
          Exit;
        end;
    end;
  end;

  case Key of
    VK_ESCAPE:
      begin
        HideSignature;
        HideCompletion;
        Key := 0;
        Exit;
      end;
    VK_LEFT:
      begin
        if HasSelection and not (ssShift in Shift) then
          MoveCaret(SelStartPos, False)
        else if ssCtrl in Shift then
          MoveCaretByWord(-1, ssShift in Shift)
        else
          MoveCaret(PrevCharPos(FCaretPos), ssShift in Shift);
        Key := 0;
        Exit;
      end;
    VK_RIGHT:
      begin
        if HasSelection and not (ssShift in Shift) then
          MoveCaret(SelEndPos, False)
        else if ssCtrl in Shift then
          MoveCaretByWord(1, ssShift in Shift)
        else
          MoveCaret(NextCharPos(FCaretPos), ssShift in Shift);
        Key := 0;
        Exit;
      end;
    VK_UP:
      begin
        MoveCaretVertical(-1, ssShift in Shift);
        Key := 0;
        Exit;
      end;
    VK_DOWN:
      begin
        MoveCaretVertical(1, ssShift in Shift);
        Key := 0;
        Exit;
      end;
    VK_HOME:
      begin
        if ssCtrl in Shift then
          MoveCaret(1, ssShift in Shift)
        else
          MoveCaretToLineEdge(False, ssShift in Shift);
        Key := 0;
        Exit;
      end;
    VK_END:
      begin
        if ssCtrl in Shift then
          MoveCaret(Length(FText) + 1, ssShift in Shift)
        else
          MoveCaretToLineEdge(True, ssShift in Shift);
        Key := 0;
        Exit;
      end;
    VK_PRIOR:
      begin
        MoveCaretVertical(-Max(1, (ClientHeight div FLineHeight) - 1), ssShift in Shift);
        Key := 0;
        Exit;
      end;
    VK_NEXT:
      begin
        MoveCaretVertical(Max(1, (ClientHeight div FLineHeight) - 1), ssShift in Shift);
        Key := 0;
        Exit;
      end;
    VK_BACK:
      begin
        if FCompletionVisible then
        begin
          if FCaretPos > FCompletionPrefixStart then
          begin
            DoBackspace;
            if FCaretPos > FCompletionPrefixStart then
              ApplyCompletionFilter
            else
              HideCompletion;
          end
          else
          begin
            HideCompletion;
            DoBackspace;
          end;
        end
        else
          DoBackspace;
        Key := 0;
        Exit;
      end;
    VK_DELETE:
      begin
        DoDelete;
        Key := 0;
        Exit;
      end;
    VK_RETURN:
      begin
        HideCompletion;
        InsertNewLine;
        Key := 0;
        Exit;
      end;
    VK_TAB:
      begin
        HideCompletion;
        DoTab;
        Key := 0;
        Exit;
      end;
  end;
end;

procedure TPascalEditor.UTF8KeyPress(var UTF8Key: TUTF8Char);
var
  ch: Char;
  wasPopup: Boolean;
  ins: string;
  p: Integer;
begin
  inherited UTF8KeyPress(UTF8Key);
  if FReadOnly then Exit;
  if (UTF8Key = '') or (UTF8Key = #13) or (UTF8Key = #10) or
     (UTF8Key = #9) or (UTF8Key = #8) or (UTF8Key = #27) then Exit;
  if (Length(UTF8Key) = 1) and (UTF8Key[1] < ' ') then Exit;
  ch := #0;
  if Length(UTF8Key) = 1 then ch := UTF8Key[1];
  if (Length(UTF8Key) = 1) and (Ord(ch) >= 128) then
  begin
    // non-ASCII single byte from old encoding; insert raw byte
  end;
  wasPopup := FCompletionVisible;
  if (ch = '.') or (ch = '(') or (ch = ')') or (ch = ';') or (ch = ',') or (ch = ' ') then
    HideCompletion;
  InsertRaw(UTF8String(UTF8Key), False);

  if ch = '.' then
  begin
    HideSignature;
    TriggerMemberCompletion;
  end
  else if ch = '(' then
  begin
    HideCompletion;
    TriggerSignatureForCurrentCall;
  end
  else if ch = ')' then
  begin
    HideSignature;
    HideCompletion;
  end
  else if wasPopup and (ch <> '.') and (ch <> '(') and (ch <> ';') and (ch <> ',') and (ch <> ' ') then
  begin
    if (FCaretPos > FCompletionPrefixStart) then
    begin
      ApplyCompletionFilter;
      if FCompletionVisible then
      begin
        ins := CandidateField(FCompletionItems[FCompletionSelected], 0);
        p := FCaretPos;
        if p < 0 then ;
      end;
    end
    else
      HideCompletion;
  end
  else if (Length(UTF8Key) > 1) and wasPopup then
  begin
    ApplyCompletionFilter;
  end;
end;

procedure TPascalEditor.SetCaretFromPoint(X, Y: Integer; AShift: Boolean);
var
  lineNo, byteCol, p, lineLen: Integer;
  raw: UTF8String;
  best, w, k: Integer;
begin
  if FTopLine < 0 then FTopLine := 0;
  lineNo := FTopLine + (Y - 4) div FLineHeight;
  if lineNo < 0 then lineNo := 0;
  if lineNo >= GetLineCount then lineNo := GetLineCount - 1;
  raw := LineText(lineNo);
  lineLen := Length(raw);
  Canvas.Font.Assign(Font);
  Canvas.Font.Style := [];
  if X <= GutterWidth + 8 - FScrollX then
    byteCol := 0
  else
  begin
    best := 0;
    w := 0;
    k := 1;
    while k <= lineLen do
    begin
      p := k;
      if raw[k] = #9 then
      begin
        w := w + Canvas.TextWidth('    ');
        Inc(k);
      end
      else
      begin
        Inc(k);
        while (k <= lineLen) and ((Ord(raw[k]) and $C0) = $80) do Inc(k);
        w := Canvas.TextWidth(ExpandTabs(Copy(raw, 1, k - 1)));
      end;
      if GutterWidth + 8 - FScrollX + w <= X then
        best := k - 1
      else
      begin
        best := p - 1;
        Break;
      end;
    end;
    if GutterWidth + 8 - FScrollX + Canvas.TextWidth(ExpandTabs(raw)) <= X then
      best := lineLen;
    byteCol := best;
  end;
  MoveCaret(LineStartPos(lineNo) + byteCol, AShift);
end;

procedure TPascalEditor.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if CanFocus then SetFocus;
  HideCompletion;
  HideSignature;
  if Button = mbLeft then
  begin
    FSelecting := True;
    SetCaretFromPoint(X, Y, ssShift in Shift);
  end;
end;

procedure TPascalEditor.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  if FSelecting and (ssLeft in Shift) then
  begin
    if Y < 4 then Y := 4;
    SetCaretFromPoint(X, Y, True);
  end;
end;

procedure TPascalEditor.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  FSelecting := False;
end;

function TPascalEditor.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
  MousePos: TPoint): Boolean;
var
  lines, visible: Integer;
begin
  Result := inherited DoMouseWheel(Shift, WheelDelta, MousePos);
  if Result then Exit;
  if ssShift in Shift then
  begin
    FScrollX := FScrollX - (WheelDelta div 120) * 40;
    if FScrollX < 0 then FScrollX := 0;
  end
  else
  begin
    lines := -(WheelDelta div 120) * 3;
    if lines = 0 then
      if WheelDelta > 0 then lines := -1 else lines := 1;
    visible := ClientHeight div FLineHeight;
    FTopLine := FTopLine + lines;
    if FTopLine < 0 then FTopLine := 0;
    if FTopLine > GetLineCount - 1 then FTopLine := GetLineCount - 1;
    if FTopLine < 0 then FTopLine := 0;
    if visible < 1 then visible := 1;
  end;
  HideCompletion;
  Invalidate;
  Result := True;
end;

procedure TPascalEditor.Resize;
begin
  inherited Resize;
  EnsureCaretVisible;
  Invalidate;
end;

procedure TPascalEditor.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure TPascalEditor.DoExit;
begin
  inherited DoExit;
  HideCompletion;
  HideSignature;
  Invalidate;
end;

function LineColFromOffset(const AText: UTF8String; AOffset: Integer;
  out ALine, ACol: Integer): Boolean;
var
  i: Integer;
begin
  if AOffset < 1 then AOffset := 1;
  if AOffset > Length(AText) + 1 then AOffset := Length(AText) + 1;
  ALine := 1;
  ACol := 1;
  for i := 1 to AOffset - 1 do
  begin
    if AText[i] = #10 then
    begin
      Inc(ALine);
      ACol := 1;
    end
    else
      Inc(ACol);
  end;
  Result := True;
end;

end.