unit zcontext_editor.itemdialog;

{ 旧 TextGame 风格的非模态属性/脚本编辑窗口。
  布局全部在 zcontext_editor.itemdialog.lfm 中声明；本单元负责绑定模型、
  属性回写、中文界面、PascalScript 语法检查，以及 SynEdit + TSynCompletion
  提供的正规脚本编辑、补全、错误行定位。多个窗口可同时打开互相参照。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Variants, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, LCLType, Menus, Buttons,
  SynEdit, SynEditTypes, SynHighlighterPas, SynCompletion,
  Z.ContextEngine.V2, Z.ContextEditor.Core,
  zcontext_editor.visuals, zcontext_editor.scriptcheck;

type
  TItemEditorKind = (ikNode, ikTask, ikNumber, ikScriptUnit);

  TItemEditorDialog = class(TForm)
    ImagesDialog: TImageList;
    PanelHeader: TPanel;
    LblDialogTitle: TLabel;
    LblDialogSubtitle: TLabel;
    LblDialogMeta: TLabel;
    LblModified: TLabel;
    PanelFooter: TPanel;
    LblDialogStatus: TLabel;
    BtnExpandScript: TBitBtn;
    BtnApply: TBitBtn;
    BtnCancel: TBitBtn;
    BtnOK: TBitBtn;
    PanelProps: TPanel;
    LblPropsHeader: TLabel;
    ScrollProps: TScrollBox;
    LblID: TLabel;
    EdID: TEdit;
    LblClass: TLabel;
    EdClass: TEdit;
    ChkExpanded: TCheckBox;
    LblSymbol: TLabel;
    EdSymbol: TEdit;
    LblText: TLabel;
    EdText: TEdit;
    LblDetail: TLabel;
    EdDetail: TEdit;
    LblF1: TLabel;
    EdF1: TEdit;
    LblF2: TLabel;
    EdF2: TEdit;
    LblF3: TLabel;
    EdF3: TEdit;
    LblF4: TLabel;
    EdF4: TEdit;
    ChkVisibledTitle: TCheckBox;
    ChkPrintTrigger: TCheckBox;
    ChkVisible: TCheckBox;
    ChkUsesPopupJump: TCheckBox;
    ChkUsedPlanJump: TCheckBox;
    ChkNoVisibleEffect: TCheckBox;
    ChkTaskExtracted: TCheckBox;
    ChkTaskSilence: TCheckBox;
    ChkTaskOpened: TCheckBox;
    ChkTaskFinished: TCheckBox;
    ChkTaskTimer: TCheckBox;
    LblMain: TLabel;
    MemoMain: TMemo;
    LblDetailMemo: TLabel;
    MemoDetail: TMemo;
    SplitterProps: TSplitter;
    PanelScript: TPanel;
    PanelScriptHeader: TPanel;
    LblScriptTitle: TLabel;
    ChkScriptActive: TCheckBox;
    LblScriptSymbol: TLabel;
    EdScriptSymbol: TEdit;
    LblScriptNote: TLabel;
    BtnCompletion: TBitBtn;
    BtnCheckSyntax: TBitBtn;
    PanelScriptStatus: TPanel;
    LblScriptStatus: TLabel;
    EditorScript: TSynEdit;
    TimerLint: TTimer;
    TimerCompletion: TTimer;

    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormResize(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ControlChanged(Sender: TObject);
    procedure EditorScriptChange(Sender: TObject);
    procedure BtnOKClick(Sender: TObject);
    procedure BtnApplyClick(Sender: TObject);
    procedure BtnCancelClick(Sender: TObject);
    procedure BtnExpandScriptClick(Sender: TObject);
    procedure BtnCompletionClick(Sender: TObject);
    procedure BtnCheckSyntaxClick(Sender: TObject);
    procedure TimerLintTimer(Sender: TObject);
    procedure TimerCompletionTimer(Sender: TObject);
    procedure EditorScriptKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure CompletionExecute(Sender: TObject);
    procedure CompletionBeforeExecute(ASender: TSynBaseCompletion;
      var ACurrentString: String; var APosition: Integer;
      var AnX, AnY: Integer; var AnResult: TOnBeforeExeucteFlags);
  private
    FKind: TItemEditorKind;
    FNode: TV2Node;
    FTask: TV2Task;
    FNumber: TV2Number;
    FUnit: TV2ScriptUnit;
    FScript: TV2Script;
    FLoading: Boolean;
    FModified: Boolean;
    FOnChanged: TNotifyEvent;
    FScriptExpanded: Boolean;
    FScriptUnitMode: Boolean;
    FDarkTheme: Boolean;
    FProjectSymbols: TStringList;
    FProjectUnits: TStringList;
    FLastLintOk: Boolean;
    FHighlighter: TSynFreePascalSyn;
    FCompletion: TSynCompletion;
    function CandidateField(const ALine: string; AIndex: Integer): string;
    procedure AddCandidate(AList: TStringList; const AValue: string);
    procedure AddGeneralCandidates(AList: TStringList);
    procedure AddMemberCandidates(AList: TStringList; const AQualifier: string);
    function QualifierBeforeDot(const ALine: string; ADotPos: Integer): string;
    function CurrentTokenPrefix(out ATokenStart: Integer): string;
    procedure ShowScriptCompletion;
    procedure UpdateCallHint;
    procedure JumpToDiagnosticLine(ALine: Integer);
    procedure SetDarkTheme(AValue: Boolean);
    procedure ApplyModifiedStyle;
    procedure SetSyntaxStatus(const AText: string; AState: Integer);
    procedure UpdateKindVisuals;
    procedure HideAllOptional;
    procedure LayoutProps;
    procedure SetRow(AIndex: Integer; const ALabel, AValue: string);
    procedure ConfigureNode;
    procedure ConfigureTask;
    procedure ConfigureNumber;
    procedure ConfigureScriptUnit;
    procedure LoadNodeValues;
    procedure LoadTaskValues;
    procedure LoadNumberValues;
    procedure LoadScriptFields;
    procedure SetModified(AValue: Boolean);
    procedure ScheduleLint;
    function RunSyntaxCheck(AShowMessage: Boolean; AJumpToError: Boolean = True): Boolean;
  public
    procedure SetProjectContext(AProject: TV2Project);
    procedure SetProjectSymbols(ASymbols: TStrings);
    procedure BindNode(ANode: TV2Node; const ADesc: string = '');
    procedure BindTask(ATask: TV2Task; const ADesc: string = '');
    procedure BindNumber(ANumber: TV2Number; const ADesc: string = '');
    procedure BindScriptUnit(AUnit: TV2ScriptUnit; const ADesc: string = '');
    function ApplyEdits: Boolean;
    function CheckScriptSyntax(AShowMessage: Boolean = False): Boolean;
    procedure FocusScript;
    property Kind: TItemEditorKind read FKind;
    property Node: TV2Node read FNode;
    property Task: TV2Task read FTask;
    property Number: TV2Number read FNumber;
    property ScriptUnit: TV2ScriptUnit read FUnit;
    property DarkTheme: Boolean read FDarkTheme write SetDarkTheme;
    property Modified: Boolean read FModified;
    property OnChanged: TNotifyEvent read FOnChanged write FOnChanged;
    property ExpandScriptOnOpen: Boolean read FScriptExpanded write FScriptExpanded;
  end;

function VariantFromDialogText(const s: string; const Old: Variant): Variant;

implementation

{$R *.lfm}

function VariantFromDialogText(const s: string; const Old: Variant): Variant;
var
  t: string;
  i64: Int64;
  d: Double;
  vt: Integer;
begin
  t := Trim(s);
  vt := VarType(Old) and varTypeMask;
  case vt of
    varBoolean:
      begin
        if SameText(t, 'true') or (t = '1') then
          Exit(True)
        else if SameText(t, 'false') or (t = '0') then
          Exit(False);
      end;
    varSmallint, varInteger, varShortInt, varByte, varWord, varLongWord, varInt64:
      begin
        if TryStrToInt64(t, i64) then
        begin
          if (i64 >= Low(Integer)) and (i64 <= High(Integer)) then
            Exit(Integer(i64))
          else
            Exit(i64);
        end;
        if TryStrToFloat(t, d) then
          Exit(d);
      end;
    varSingle, varDouble, varCurrency:
      begin
        if TryStrToFloat(t, d) then
          Exit(d);
        if TryStrToInt64(t, i64) then
          Exit(Double(i64));
      end;
  end;
  Result := Variant(U8Text(s));
end;

{ ============================ lifecycle ================================ }

procedure TItemEditorDialog.FormCreate(Sender: TObject);
begin
  FKind := ikNode;
  FNode := nil;
  FTask := nil;
  FNumber := nil;
  FUnit := nil;
  FScript := nil;
  FLoading := False;
  FModified := False;
  FScriptExpanded := True;
  FScriptUnitMode := False;
  FDarkTheme := False;
  FLastLintOk := True;
  FProjectSymbols := TStringList.Create;
  FProjectUnits := TStringList.Create;
  TimerLint.Enabled := False;
  KeyPreview := True;
  OnResize := FormResize;
  OnShow := FormShow;
  if Assigned(ScrollProps) then
    ScrollProps.HorzScrollBar.Visible := False;
  LoadToolIcons(ImagesDialog);
  FHighlighter := TSynFreePascalSyn.Create(Self);
  ConfigureDelphiPascalHighlighter(FHighlighter);
  EditorScript.Highlighter := FHighlighter;
  EditorScript.Font.Name := 'Consolas';
  EditorScript.Font.Height := -16;
  EditorScript.Gutter.Visible := True;
  EditorScript.Gutter.AutoSize := True;
  EditorScript.Options := EditorScript.Options + [eoAutoIndent, eoTabsToSpaces,
    eoBracketHighlight, eoPersistentCaret];
  EditorScript.TabWidth := 2;
  FCompletion := TSynCompletion.Create(Self);
  FCompletion.Editor := EditorScript;
  FCompletion.OnExecute := CompletionExecute;
  FCompletion.OnBeforeExecute := CompletionBeforeExecute;
  FCompletion.LinesInWindow := 12;
  FCompletion.Width := 300;
  FCompletion.ShowSizeDrag := True;
  FCompletion.AutoUseSingleIdent := True;
  FCompletion.ShortCut := ShortCut(VK_SPACE, [ssCtrl]);
  TimerCompletion := TTimer.Create(Self);
  TimerCompletion.Interval := 30;
  TimerCompletion.Enabled := False;
  TimerCompletion.OnTimer := TimerCompletionTimer;
  EditorScript.OnKeyUp := EditorScriptKeyUp;
  FCompletion.ShortCut := Menus.ShortCut(Ord(' '), [ssCtrl]);
  ChkScriptActive.Visible := False;
  LblScriptSymbol.Visible := False;
  EdScriptSymbol.Visible := False;
  BtnExpandScript.Visible := False;
  ApplyModifiedStyle;
  SetSyntaxStatus('语法状态：尚未检查', 0);
  LblDialogStatus.Caption := '修改后点击“应用”写入内存，点击“确定”应用并关闭；可同时打开多个窗口互相参照。';
end;

procedure TItemEditorDialog.FormDestroy(Sender: TObject);
begin
  FProjectUnits.Free;
  FProjectSymbols.Free;
end;

procedure TItemEditorDialog.FormShow(Sender: TObject);
begin
  if Trim(EditorScript.Text) <> '' then
    ScheduleLint;
end;

procedure TItemEditorDialog.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if FModified then
  begin
    if MessageDlg('当前窗口有尚未应用的修改，确定放弃？', mtConfirmation,
      [mbYes, mbNo], 0) <> mrYes then
      CanClose := False;
  end;
end;

procedure TItemEditorDialog.FormResize(Sender: TObject);
begin
  if PanelProps.Visible and not FScriptUnitMode then
    LayoutProps;
end;

procedure TItemEditorDialog.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) and (ActiveControl is TEdit) then
  begin
    BtnOKClick(Sender);
    Key := 0;
    Exit;
  end;
  if Key = VK_F7 then
  begin
    RunSyntaxCheck(True);
    Key := 0;
  end
  else if (Key = 32) and (ssCtrl in Shift) then
  begin
    ShowScriptCompletion;
    Key := 0;
  end;
end;

{ ============================ state / status ========================== }

procedure TItemEditorDialog.SetDarkTheme(AValue: Boolean);
begin
  { 编辑器统一使用 Windows 原生单主题；保留属性以兼容调用方。 }
  FDarkTheme := False;
end;

procedure TItemEditorDialog.ApplyModifiedStyle;
begin
  if FModified then
  begin
    LblModified.Caption := '已修改 · 待应用';
    LblModified.Font.Color := clMaroon;
  end
  else
  begin
    LblModified.Caption := '未修改';
    LblModified.Font.Color := clGray;
  end;
end;

procedure TItemEditorDialog.SetSyntaxStatus(const AText: string; AState: Integer);
begin
  LblScriptStatus.Caption := AText;
  case AState of
    1: LblScriptStatus.Font.Color := clGreen;
    2: LblScriptStatus.Font.Color := clRed;
    3: LblScriptStatus.Font.Color := clOlive;
  else
    LblScriptStatus.Font.Color := clGray;
  end;
end;

procedure TItemEditorDialog.UpdateKindVisuals;
begin
  { 原生界面不再绘制彩色类型徽标，类型信息显示在标题与元信息中。 }
end;

procedure TItemEditorDialog.SetModified(AValue: Boolean);
begin
  FModified := AValue;
  ApplyModifiedStyle;
end;

procedure TItemEditorDialog.ControlChanged(Sender: TObject);
begin
  if FLoading then Exit;
  SetModified(True);
  LblDialogStatus.Caption := '属性已修改，尚未写入内存。';
  if (Sender = ChkScriptActive) or (Sender = EdScriptSymbol) or
     (FScriptUnitMode and (Sender = EdText)) then
    ScheduleLint;
end;

procedure TItemEditorDialog.EditorScriptChange(Sender: TObject);
begin
  if FLoading then Exit;
  SetModified(True);
  LblDialogStatus.Caption := '脚本已修改，尚未写入内存。';
  UpdateCallHint;
  ScheduleLint;
end;

procedure TItemEditorDialog.ScheduleLint;
begin
  if FLoading then Exit;
  TimerLint.Enabled := False;
  TimerLint.Enabled := True;
  SetSyntaxStatus('语法状态：内容已修改，等待自动检查…', 0);
end;

procedure TItemEditorDialog.TimerLintTimer(Sender: TObject);
begin
  TimerLint.Enabled := False;
  if FLoading then Exit;
  { 自动检查只更新状态，不抢光标/选区，避免打断输入。 }
  RunSyntaxCheck(False, False);
end;

procedure TItemEditorDialog.JumpToDiagnosticLine(ALine: Integer);
var
  p: TPoint;
  lineLen: Integer;
begin
  if ALine < 1 then ALine := 1;
  if ALine > EditorScript.Lines.Count then
    ALine := EditorScript.Lines.Count;
  if ALine < 1 then Exit;
  lineLen := Length(UTF8String(EditorScript.Lines[ALine - 1]));
  EditorScript.CaretX := 1;
  EditorScript.CaretY := ALine;
  p.X := 1;
  p.Y := ALine;
  EditorScript.BlockBegin := p;
  p.X := lineLen + 1;
  EditorScript.BlockEnd := p;
  EditorScript.SetFocus;
  EditorScript.MoveCaretToVisibleArea;
end;

function TItemEditorDialog.RunSyntaxCheck(AShowMessage: Boolean; AJumpToError: Boolean): Boolean;
var
  kind: TZEditorScriptKind;
  report, firstPart, src, unitName, head: string;
  errLine: Integer;
begin
  src := EditorScript.Text;
  if Trim(src) = '' then
  begin
    FLastLintOk := True;
    SetSyntaxStatus('语法状态：脚本为空，不会随工程编译。', 0);
    Result := True;
    Exit;
  end;
  unitName := 'ZEditorCheck';
  if FKind = ikScriptUnit then
  begin
    if FUnit <> nil then
      unitName := string(FUnit.Name);
    head := Trim(Copy(StringReplace(src, #13#10, #10, [rfReplaceAll]), 1, 5));
    if SameText(Copy(head, 1, 5), 'unit ') or SameText(head, 'unit'#10) then
      kind := eskPascalUnit
    else
      kind := eskLegacyLibrary;
  end
  else
    kind := eskLegacyFragment;

  SetSyntaxStatus('语法状态：正在检查…', 0);
  Application.ProcessMessages;
  Result := CheckPascalScriptSource(src, kind, unitName, FProjectUnits, report);
  FLastLintOk := Result;
  if Result then
  begin
    SetSyntaxStatus('语法状态：通过 ✓  ' + report, 1);
    LblDialogStatus.Caption := report;
  end
  else
  begin
    firstPart := StringReplace(report, #13#10, '；', [rfReplaceAll]);
    firstPart := StringReplace(firstPart, #10, '；', [rfReplaceAll]);
    if Length(firstPart) > 140 then
      firstPart := Copy(firstPart, 1, 139) + '…';
    SetSyntaxStatus('语法状态：未通过 — ' + firstPart, 2);
    errLine := FirstDiagnosticLine(report);
    if errLine > 0 then
    begin
      if AJumpToError then
      begin
        JumpToDiagnosticLine(errLine);
        LblDialogStatus.Caption := '语法检测未通过，已定位到第 ' + IntToStr(errLine) + ' 行。';
      end
      else
        LblDialogStatus.Caption := '语法检测未通过（第 ' + IntToStr(errLine) + ' 行）：' + firstPart;
    end
    else
      LblDialogStatus.Caption := '语法检测未通过：' + firstPart;
  end;
end;

function TItemEditorDialog.CheckScriptSyntax(AShowMessage: Boolean): Boolean;
begin
  TimerLint.Enabled := False;
  Result := RunSyntaxCheck(AShowMessage);
end;

{ ============================ completion ============================== }

function TItemEditorDialog.CandidateField(const ALine: string; AIndex: Integer): string;
var
  parts: TStringList;
begin
  Result := '';
  parts := TStringList.Create;
  try
    parts.StrictDelimiter := True;
    parts.Delimiter := #9;
    parts.DelimitedText := ALine;
    if (AIndex >= 0) and (AIndex < parts.Count) then
      Result := parts[AIndex];
  finally
    parts.Free;
  end;
end;

procedure TItemEditorDialog.AddCandidate(AList: TStringList; const AValue: string);
begin
  if (AList = nil) or (AValue = '') then Exit;
  if AList.IndexOf(AValue) < 0 then
    AList.Add(AValue);
end;

procedure TItemEditorDialog.AddGeneralCandidates(AList: TStringList);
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
  for i := 0 to High(Keywords) do AddCandidate(AList, Keywords[i]);
  for i := 0 to High(Types) do AddCandidate(AList, Types[i]);
  for i := 0 to High(Builtins) do AddCandidate(AList, Builtins[i]);
  for i := 0 to High(Hosts) do AddCandidate(AList, Hosts[i]);
  for i := 0 to High(Units) do AddCandidate(AList, Units[i]);
  for i := 0 to FProjectSymbols.Count - 1 do
    AddCandidate(AList, CandidateField(FProjectSymbols[i], 0));
end;

procedure TItemEditorDialog.AddMemberCandidates(AList: TStringList; const AQualifier: string);
var
  low: string;
  i: Integer;
  n, k: string;
begin
  low := LowerCase(Trim(AQualifier));
  if low = 'game' then
  begin
    AddCandidate(AList, 'InterfaceEngine');
    AddCandidate(AList, 'Engine');
    AddCandidate(AList, 'NM');
    AddCandidate(AList, 'Task');
    AddCandidate(AList, 'Node');
    for i := 0 to FProjectSymbols.Count - 1 do
    begin
      n := CandidateField(FProjectSymbols[i], 0);
      k := CandidateField(FProjectSymbols[i], 1);
      if (k = '数值') or (k = '任务') or (k = '工程') then
        AddCandidate(AList, n);
    end;
    Exit;
  end;
  if (low = 'game.interfaceengine') or (low = 'game.engine') or
     (low = 'interfaceengine') or (low = 'engine') then
  begin
    AddCandidate(AList, 'PostTextInfo');
    AddCandidate(AList, 'PostObjectTextInfo');
    AddCandidate(AList, 'PostHighlightText');
    AddCandidate(AList, 'NodeJump');
    AddCandidate(AList, 'PopupJump');
    AddCandidate(AList, 'OpenNumber');
    AddCandidate(AList, 'CloseNumber');
    AddCandidate(AList, 'ShowTask');
    AddCandidate(AList, 'Click');
    AddCandidate(AList, 'Update');
    AddCandidate(AList, 'Clear');
    AddCandidate(AList, 'Quit');
    AddCandidate(AList, 'NumberByIndex');
    AddCandidate(AList, 'RootNode');
    AddCandidate(AList, 'Interactive');
    AddCandidate(AList, 'InteractiveText');
    AddCandidate(AList, 'Task');
    AddCandidate(AList, 'CurrentTask');
    AddCandidate(AList, 'PopupBack');
    AddCandidate(AList, 'NumberCount');
    AddCandidate(AList, 'GameSpeed');
    AddCandidate(AList, 'NumberIsOpen');
    AddCandidate(AList, 'NodeIsActive');
    AddCandidate(AList, 'CloseAllNumber');
    AddCandidate(AList, 'DisableSaveState');
    AddCandidate(AList, 'EnabledSaveState');
    Exit;
  end;
  if (low = 'node') or (low = 'rootnode') then
  begin
    AddCandidate(AList, 'Text');
    AddCandidate(AList, 'Path');
    AddCandidate(AList, 'OriginText');
    AddCandidate(AList, 'Visible');
    AddCandidate(AList, 'Detail');
    AddCandidate(AList, 'ActiveOriginTextIndex');
    AddCandidate(AList, 'JumpInteractiveNode');
    AddCandidate(AList, 'ActivePlanIndex');
    AddCandidate(AList, 'PlanJumpTable');
    AddCandidate(AList, 'UserVariants');
    AddCandidate(AList, 'FromPath');
    AddCandidate(AList, 'GetOwnerInteractiveNode');
    Exit;
  end;
  if (low = 'task') or (low = 'currenttask') then
  begin
    AddCandidate(AList, 'Open');
    AddCandidate(AList, 'Close');
    AddCandidate(AList, 'Finish');
    AddCandidate(AList, 'UnFinish');
    AddCandidate(AList, 'ResetProgressState');
    AddCandidate(AList, 'IsOpened');
    AddCandidate(AList, 'IsFinished');
    AddCandidate(AList, 'IsClose');
    AddCandidate(AList, 'Name');
    AddCandidate(AList, 'Text');
    AddCandidate(AList, 'StateInformation');
    AddCandidate(AList, 'TriggerCycle');
    AddCandidate(AList, 'EnabledTimer');
    AddCandidate(AList, 'Silence');
    AddCandidate(AList, 'ID');
    Exit;
  end;
  if (low = 'nm') or (low = 'numbermodule') then
  begin
    AddCandidate(AList, 'CurrentValue');
    AddCandidate(AList, 'OriginValue');
    AddCandidate(AList, 'CurrentAsInteger');
    AddCandidate(AList, 'CurrentAsDouble');
    AddCandidate(AList, 'CurrentAsSingle');
    AddCandidate(AList, 'CurrentAsString');
    AddCandidate(AList, 'CurrentAsBool');
    AddCandidate(AList, 'OriginAsInteger');
    AddCandidate(AList, 'OriginAsDouble');
    AddCandidate(AList, 'OriginAsBool');
    AddCandidate(AList, 'Name');
    AddCandidate(AList, 'SymbolName');
    AddCandidate(AList, 'Description');
    AddCandidate(AList, 'DetailDescription');
    AddCandidate(AList, 'UpdateValue');
    AddCandidate(AList, 'DoClick');
    Exit;
  end;
  AddGeneralCandidates(AList);
end;

function IsIdentChar(C: Char): Boolean;
begin
  Result := (C = '_') or (C in ['A'..'Z', 'a'..'z', '0'..'9']);
end;

function TItemEditorDialog.CurrentTokenPrefix(out ATokenStart: Integer): string;
var
  line: string;
  p, col: Integer;
begin
  line := EditorScript.LineText;
  col := EditorScript.CaretX;
  if col < 1 then col := 1;
  if col > Length(line) + 1 then col := Length(line) + 1;
  p := col - 1;
  while (p >= 1) and (p <= Length(line)) and IsIdentChar(line[p]) do
    Dec(p);
  ATokenStart := p + 1;
  Result := Copy(line, ATokenStart, col - ATokenStart);
end;

function TItemEditorDialog.QualifierBeforeDot(const ALine: string; ADotPos: Integer): string;
var
  p, wStart: Integer;
  parts: TStringList;
  w: string;
begin
  Result := '';
  parts := TStringList.Create;
  try
    p := ADotPos - 1;
    while p >= 1 do
    begin
      while (p >= 1) and (ALine[p] in [' ', #9]) do Dec(p);
      if p < 1 then Break;
      wStart := p;
      while (p >= 1) and IsIdentChar(ALine[p]) do Dec(p);
      if p = wStart then Break;
      w := Copy(ALine, p + 1, wStart - p);
      parts.Insert(0, w);
      while (p >= 1) and (ALine[p] in [' ', #9]) do Dec(p);
      if (p >= 1) and (ALine[p] = '.') then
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

procedure TItemEditorDialog.CompletionExecute(Sender: TObject);
var
  line, token, qual: string;
  tokenStart, dotPos, i: Integer;
  list: TStringList;
begin
  if (Sender <> FCompletion) then Exit;
  line := EditorScript.LineText;
  token := CurrentTokenPrefix(tokenStart);
  if tokenStart = 0 then tokenStart := 1;
  qual := '';
  if tokenStart > 1 then
  begin
    dotPos := tokenStart - 1;
    if (dotPos >= 1) and (dotPos <= Length(line)) and (line[dotPos] = '.') then
      qual := QualifierBeforeDot(line, dotPos);
  end;
  list := TStringList.Create;
  try
    if qual <> '' then
      AddMemberCandidates(list, qual)
    else
      AddGeneralCandidates(list);
    if list.Count = 0 then
      AddGeneralCandidates(list);
    FCompletion.ItemList.Clear;
    for i := 0 to list.Count - 1 do
      FCompletion.ItemList.Add(list[i]);
  finally
    list.Free;
  end;
end;

procedure TItemEditorDialog.CompletionBeforeExecute(ASender: TSynBaseCompletion;
  var ACurrentString: String; var APosition: Integer;
  var AnX, AnY: Integer; var AnResult: TOnBeforeExeucteFlags);
var
  mon: TMonitor;
  r: TRect;
  w, h: Integer;
begin
  AnResult := [];
  w := 330;
  h := 260;
  mon := Screen.MonitorFromPoint(Point(AnX, AnY));
  if mon <> nil then
  begin
    r := mon.WorkAreaRect;
    if AnX + w > r.Right then AnX := r.Right - w;
    if AnX < r.Left then AnX := r.Left;
    if AnY + h > r.Bottom then AnY := r.Bottom - h;
    if AnY < r.Top then AnY := r.Top;
  end;
end;

procedure TItemEditorDialog.EditorScriptKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = Ord('.') then
  begin
    TimerCompletion.Enabled := False;
    TimerCompletion.Enabled := True;
  end;
end;

procedure TItemEditorDialog.TimerCompletionTimer(Sender: TObject);
var
  lineText: string;
  pos: Integer;
begin
  TimerCompletion.Enabled := False;
  if FLoading or EditorScript.ReadOnly then Exit;
  if not EditorScript.Focused then Exit;
  lineText := EditorScript.LineText;
  pos := EditorScript.CaretX;
  if (pos > 1) and (pos - 2 < Length(lineText)) and (lineText[pos - 1] = '.') then
    ShowScriptCompletion;
end;
procedure TItemEditorDialog.UpdateCallHint;
var
  line, ident, low: string;
  pos, p, e: Integer;
  sig: string;
begin
  if not Assigned(LblScriptNote) then Exit;
  line := EditorScript.LineText;
  pos := EditorScript.CaretX;
  if (pos <= 1) or (pos - 1 > Length(line)) then Exit;
  if line[pos - 1] = ')' then
  begin
    LblScriptNote.Caption := '脚本提示：输入 . 或 Ctrl+空格触发补全；F7 语法检查';
    Exit;
  end;
  if line[pos - 1] <> '(' then Exit;
  p := pos - 2;
  while (p >= 1) and (line[p] in [' ', #9]) do Dec(p);
  e := p;
  while (p >= 1) and (line[p] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do Dec(p);
  ident := Copy(line, p + 1, e - p);
  low := LowerCase(ident);
  if low = 'max' then sig := 'Max(a, b) : Integer/Variant'
  else if low = 'min' then sig := 'Min(a, b) : Integer/Variant'
  else if low = 'format' then sig := 'Format(格式字符串, 参数数组) : String'
  else if low = 'copy' then sig := 'Copy(源字符串, 起始位置, 长度) : String'
  else if low = 'pos' then sig := 'Pos(子串, 源字符串) : Integer'
  else if low = 'strtointdef' then sig := 'StrToIntDef(文本, 默认值) : Integer'
  else if low = 'assigned' then sig := 'Assigned(对象/指针) : Boolean'
  else if low = 'hostgame' then sig := 'HostGame() : TContextGameHost'
  else if low = 'selfobject' then sig := 'SelfObject() : TObject'
  else if low = 'uvget' then sig := 'UVGet(对象, 键名) : Variant'
  else if low = 'uvset' then sig := 'UVSet(对象, 键名, 值)'
  else if low = 'randomrange' then sig := 'RandomRange(最小值, 最大值) : Integer'
  else if low = 'nmvartostr' then sig := 'NMVarToStr(值) : String'
  else if low = 'posttextinfo' then sig := 'PostTextInfo(文本 : String)'
  else if low = 'postobjecttextinfo' then sig := 'PostObjectTextInfo(对象, 文本 : String)'
  else if low = 'showtask' then sig := 'ShowTask(任务 : TTaskBase)'
  else if low = 'nodejump' then sig := 'NodeJump(节点路径 : String)'
  else if low = 'popupjump' then sig := 'PopupJump(节点路径 : String)'
  else if low = 'opennumber' then sig := 'OpenNumber(数值模块 [, 是否显示 : Boolean])'
  else if low = 'closenumber' then sig := 'CloseNumber(数值模块)'
  else if low = 'click' then sig := 'Click(节点)'
  else if low = 'frompath' then sig := 'FromPath(节点路径 : String) : TContextEngineNode'
  else if low = 'finish' then sig := 'Finish()'
  else if low = 'unfinish' then sig := 'UnFinish()'
  else if low = 'open' then sig := 'Open()'
  else if low = 'close' then sig := 'Close()'
  else if low = 'doclick' then sig := 'DoClick() : Boolean'
  else if low = 'updatevalue' then sig := 'UpdateValue()'
  else if low = 'nm' then sig := 'NM(名称 : String) : TNumberModule'
  else if low = 'task' then sig := 'Task(名称 : String) : TTaskBase'
  else if low = 'node' then sig := 'Node(符号 : String) : TContextEngineNode'
  else if low = 'update' then sig := 'Update()'
  else if low = 'clear' then sig := 'Clear()'
  else if low = 'quit' then sig := 'Quit()'
  else if ident <> '' then sig := ident + '(...) — 暂无内置参数签名'
  else Exit;
  LblScriptNote.Caption := '调用提示：' + sig;
end;
procedure TItemEditorDialog.ShowScriptCompletion;
begin
  if EditorScript.ReadOnly then Exit;
  EditorScript.SetFocus;
  EditorScript.CommandProcessor(ecSynCompletionExecute, '', nil);
end;

{ ============================ props layout ============================ }

procedure TItemEditorDialog.HideAllOptional;
begin
  LblID.Visible := False; EdID.Visible := False;
  LblClass.Visible := False; EdClass.Visible := False;
  ChkExpanded.Visible := False;
  LblSymbol.Visible := False; EdSymbol.Visible := False;
  LblText.Visible := False; EdText.Visible := False;
  LblDetail.Visible := False; EdDetail.Visible := False;
  LblF1.Visible := False; EdF1.Visible := False;
  LblF2.Visible := False; EdF2.Visible := False;
  LblF3.Visible := False; EdF3.Visible := False;
  LblF4.Visible := False; EdF4.Visible := False;
  ChkVisibledTitle.Visible := False;
  ChkPrintTrigger.Visible := False;
  ChkVisible.Visible := False;
  ChkUsesPopupJump.Visible := False;
  ChkUsedPlanJump.Visible := False;
  ChkNoVisibleEffect.Visible := False;
  ChkTaskExtracted.Visible := False;
  ChkTaskSilence.Visible := False;
  ChkTaskOpened.Visible := False;
  ChkTaskFinished.Visible := False;
  ChkTaskTimer.Visible := False;
  LblMain.Visible := False; MemoMain.Visible := False;
  LblDetailMemo.Visible := False; MemoDetail.Visible := False;
  ChkScriptActive.Visible := False;
  LblScriptSymbol.Visible := False;
  EdScriptSymbol.Visible := False;
end;

procedure TItemEditorDialog.SetRow(AIndex: Integer; const ALabel, AValue: string);
begin
  case AIndex of
    1: begin LblF1.Visible := True; EdF1.Visible := True; LblF1.Caption := ALabel; EdF1.Text := AValue; end;
    2: begin LblF2.Visible := True; EdF2.Visible := True; LblF2.Caption := ALabel; EdF2.Text := AValue; end;
    3: begin LblF3.Visible := True; EdF3.Visible := True; LblF3.Caption := ALabel; EdF3.Text := AValue; end;
    4: begin LblF4.Visible := True; EdF4.Visible := True; LblF4.Caption := ALabel; EdF4.Text := AValue; end;
  end;
end;

procedure TItemEditorDialog.LayoutProps;
var
  y, innerW: Integer;

  procedure PlacePair(ALabel: TControl; AEdit: TControl);
  begin
    if not ALabel.Visible then Exit;
    AEdit.Visible := True;
    ALabel.Left := 12;
    ALabel.Top := y + 3;
    ALabel.Width := 120;
    AEdit.Left := 138;
    AEdit.Top := y;
    AEdit.Width := innerW - 138;
    Inc(y, 34);
  end;

  procedure PlaceCheck(ACheck: TCheckBox);
  begin
    if not ACheck.Visible then Exit;
    ACheck.Left := 12;
    ACheck.Top := y;
    ACheck.Width := innerW - 24;
    Inc(y, 28);
  end;

  procedure PlaceMemo(ALabel: TLabel; AMemo: TMemo; AHeight: Integer);
  begin
    if not ALabel.Visible then Exit;
    ALabel.Left := 12;
    ALabel.Top := y;
    ALabel.Width := innerW - 24;
    Inc(y, 22);
    AMemo.Left := 12;
    AMemo.Top := y;
    AMemo.Width := innerW - 20;
    AMemo.Height := AHeight;
    Inc(y, AHeight + 10);
  end;

begin
  if ScrollProps = nil then Exit;
  innerW := ScrollProps.Width - 20;
  if innerW < 380 then innerW := 380;
  y := 8;
  PlacePair(LblID, EdID);
  PlacePair(LblClass, EdClass);
  PlaceCheck(ChkExpanded);
  PlacePair(LblSymbol, EdSymbol);
  PlacePair(LblText, EdText);
  PlacePair(LblDetail, EdDetail);
  PlacePair(LblF1, EdF1);
  PlacePair(LblF2, EdF2);
  PlacePair(LblF3, EdF3);
  PlacePair(LblF4, EdF4);
  PlaceCheck(ChkVisibledTitle);
  PlaceCheck(ChkPrintTrigger);
  PlaceCheck(ChkVisible);
  PlaceCheck(ChkUsesPopupJump);
  PlaceCheck(ChkUsedPlanJump);
  PlaceCheck(ChkNoVisibleEffect);
  PlaceCheck(ChkTaskExtracted);
  PlaceCheck(ChkTaskSilence);
  PlaceCheck(ChkTaskOpened);
  PlaceCheck(ChkTaskFinished);
  PlaceCheck(ChkTaskTimer);
  PlaceMemo(LblMain, MemoMain, 100);
  PlaceMemo(LblDetailMemo, MemoDetail, 76);
  ScrollProps.HorzScrollBar.Range := innerW;
  ScrollProps.VertScrollBar.Range := y + 8;
end;

procedure TItemEditorDialog.ConfigureNode;
var
  cls: string;
begin
  HideAllOptional;
  FScriptUnitMode := False;
  FScriptExpanded := True;
  BtnExpandScript.Visible := False;
  PanelProps.Visible := True;
  SplitterProps.Visible := True;
  PanelScript.Visible := True;
  cls := string(FNode.Cls);
  LblDialogTitle.Caption := '节点属性编辑器';
  LblDialogSubtitle.Caption := '修改上下文文本、跳转关系与触发脚本；确定或应用后写入工程。';
  LblDialogMeta.Caption := '上下文节点 · ' + TypeClassLabel(cls);
  if Trim(cls) <> '' then
    LblDialogMeta.Caption := LblDialogMeta.Caption + '；' + cls;
  LblClass.Caption := '节点类型';
  LblID.Caption := '节点编号';
  ChkExpanded.Caption := '在结构树中默认展开此节点';
  ChkExpanded.Visible := True;
  LblID.Visible := True; EdID.Visible := True;
  LblClass.Visible := True; EdClass.Visible := True;
  LblText.Visible := True; EdText.Visible := True;
  LblText.Caption := '显示文本';

  if SameText(cls, 'Root') then
  begin
    LblSymbol.Visible := True; EdSymbol.Visible := True;
    LblSymbol.Caption := '入口路径';
    EdSymbol.Hint := '根节点的默认入口路径';
  end
  else if SameText(cls, 'Interactive') then
  begin
    LblText.Caption := '章节标题';
    SetRow(1, '可见正文索引', '');
    ChkVisibledTitle.Visible := True;
    ChkPrintTrigger.Visible := True;
    LblMain.Visible := True;
    LblMain.Caption := '交互正文（每行一条）';
    MemoMain.Visible := True;
  end
  else if SameText(cls, 'InteractiveSub') then
  begin
    LblDetail.Visible := True; EdDetail.Visible := True;
    LblDetail.Caption := '选项详情';
    SetRow(1, '跳转路径', '');
    SetRow(2, '关联任务进度编号', '');
    SetRow(3, '计划跳转索引', '');
    ChkVisible.Visible := True;
    ChkUsesPopupJump.Visible := True;
    ChkUsedPlanJump.Visible := True;
    ChkNoVisibleEffect.Visible := True;
    LblMain.Visible := True;
    LblMain.Caption := '计划跳转表（每行一条）';
    MemoMain.Visible := True;
  end
  else if IsPopupBackClass(cls) then
  begin
    ChkVisible.Visible := True;
  end
  else if SameText(cls, 'Introduce') then
  begin
    LblSymbol.Visible := True; EdSymbol.Visible := True;
    LblSymbol.Caption := '引导目标路径';
    EdSymbol.Hint := '引导节点跳转目标路径';
  end;
  LayoutProps;
end;

procedure TItemEditorDialog.ConfigureTask;
begin
  HideAllOptional;
  FScriptUnitMode := False;
  FScriptExpanded := True;
  BtnExpandScript.Visible := False;
  PanelProps.Visible := True;
  SplitterProps.Visible := True;
  PanelScript.Visible := True;
  LblDialogTitle.Caption := '任务属性编辑器';
  LblDialogSubtitle.Caption := '修改任务名称、状态、计时参数与任务脚本。';
  LblDialogMeta.Caption := '任务 · ' + string(FTask.Cls);
  LblID.Visible := True; EdID.Visible := True; LblID.Caption := '任务编号';
  LblClass.Visible := True; EdClass.Visible := True; LblClass.Caption := '任务类型';
  LblSymbol.Visible := True; EdSymbol.Visible := True; LblSymbol.Caption := '标记';
  LblText.Visible := True; EdText.Visible := True; LblText.Caption := '任务名称';
  LblDetail.Visible := True; EdDetail.Visible := True; LblDetail.Caption := '状态信息';
  SetRow(1, '计时周期（秒）', '');
  SetRow(2, '已用时间（秒）', '');
  ChkVisible.Visible := True; ChkVisible.Caption := '可见';
  ChkTaskExtracted.Visible := True; ChkTaskExtracted.Caption := '已提取任务';
  ChkTaskSilence.Visible := True; ChkTaskSilence.Caption := '静默任务';
  ChkTaskOpened.Visible := True; ChkTaskOpened.Caption := '任务已打开';
  ChkTaskFinished.Visible := True; ChkTaskFinished.Caption := '任务已完成';
  ChkTaskTimer.Visible := True; ChkTaskTimer.Caption := '启用计时';
  LblMain.Visible := True; LblMain.Caption := '任务文本（可多行）'; MemoMain.Visible := True;
  LblDetailMemo.Visible := True; LblDetailMemo.Caption := '任务描述（每行一条）'; MemoDetail.Visible := True;
  LayoutProps;
end;

procedure TItemEditorDialog.ConfigureNumber;
begin
  HideAllOptional;
  FScriptUnitMode := False;
  FScriptExpanded := True;
  BtnExpandScript.Visible := False;
  PanelProps.Visible := True;
  SplitterProps.Visible := True;
  PanelScript.Visible := True;
  LblDialogTitle.Caption := '数值模块属性编辑器';
  LblDialogSubtitle.Caption := '修改数值名称、符号、初始值/当前值与脚本。';
  LblDialogMeta.Caption := '数值模块 · ' + string(FNumber.Name);
  LblSymbol.Visible := True; EdSymbol.Visible := True; LblSymbol.Caption := '符号名称';
  LblText.Visible := True; EdText.Visible := True; LblText.Caption := '显示名称';
  SetRow(1, '初始值', '');
  SetRow(2, '当前值', '');
  LblMain.Visible := True; LblMain.Caption := '说明'; MemoMain.Visible := True;
  LblDetailMemo.Visible := True; LblDetailMemo.Caption := '详细说明'; MemoDetail.Visible := True;
  LayoutProps;
end;

procedure TItemEditorDialog.ConfigureScriptUnit;
begin
  HideAllOptional;
  FScriptUnitMode := True;
  FScriptExpanded := True;
  PanelProps.Visible := True;
  SplitterProps.Visible := True;
  PanelScript.Visible := True;
  LblDialogTitle.Caption := '脚本库单元编辑器';
  LblDialogSubtitle.Caption := '编辑项目脚本库单元；右侧为 SynEdit Pascal 脚本编辑器。';
  LblDialogMeta.Caption := '脚本库单元 · PascalScript';
  LblText.Visible := True; EdText.Visible := True;
  LblText.Left := 12; LblText.Width := 120; LblText.Top := 16; LblText.Caption := '脚本单元名称';
  EdText.Left := 138; EdText.Top := 12; EdText.Width := 250; EdText.Height := 26;
  ScrollProps.HorzScrollBar.Range := 400;
  ScrollProps.VertScrollBar.Range := 80;
  LblScriptTitle.Caption := '脚本源码';
  ChkScriptActive.Visible := False;
  LblScriptSymbol.Visible := False;
  EdScriptSymbol.Visible := False;
  LblScriptNote.Caption := '脚本库源码（PascalScript）：保存后随工程写入。';
  BtnExpandScript.Visible := False;
  EditorScript.ReadOnly := False;
end;

procedure TItemEditorDialog.LoadScriptFields;
begin
  ChkScriptActive.Visible := FScript <> nil;
  LblScriptSymbol.Visible := FScript <> nil;
  EdScriptSymbol.Visible := FScript <> nil;
  LblScriptNote.Visible := True;
  if FScript <> nil then
  begin
    ChkScriptActive.Checked := FScript.Active;
    EdScriptSymbol.Text := LclText(FScript.SymbolName);
    EditorScript.Lines.Assign(FScript.Code);
  end
  else
    EditorScript.Text := '';
end;

procedure TItemEditorDialog.LoadNodeValues;
var
  cls: string;
begin
  cls := string(FNode.Cls);
  EdID.Text := IntToStr(FNode.ID);
  EdClass.Text := LclText(FNode.Cls);
  ChkExpanded.Checked := FNode.Expanded;
  EdSymbol.Text := '';
  EdText.Text := LclText(FNode.Text);
  EdDetail.Text := '';
  EdF1.Text := ''; EdF2.Text := ''; EdF3.Text := ''; EdF4.Text := '';
  ChkVisibledTitle.Checked := False;
  ChkPrintTrigger.Checked := False;
  ChkVisible.Checked := False;
  ChkUsesPopupJump.Checked := False;
  ChkUsedPlanJump.Checked := False;
  ChkNoVisibleEffect.Checked := False;
  MemoMain.Lines.Clear;
  MemoDetail.Lines.Clear;
  if SameText(cls, 'Root') then
    EdSymbol.Text := LclText(FNode.Entry)
  else if SameText(cls, 'Interactive') then
  begin
    EdF1.Text := IntToStr(FNode.ActiveOriginTextIndex);
    ChkVisibledTitle.Checked := FNode.VisibledTitle;
    ChkPrintTrigger.Checked := FNode.PrintTriggerInfo;
    MemoMain.Lines.Assign(FNode.OriginText);
  end
  else if SameText(cls, 'InteractiveSub') then
  begin
    EdDetail.Text := LclText(FNode.Detail);
    EdF1.Text := LclText(FNode.Jump);
    EdF2.Text := IntToStr(FNode.LinkTaskProgress);
    EdF3.Text := IntToStr(FNode.ActivePlanIndex);
    ChkVisible.Checked := FNode.Visible;
    ChkUsesPopupJump.Checked := FNode.UsesPopupJump;
    ChkUsedPlanJump.Checked := FNode.UsedPlanJump;
    ChkNoVisibleEffect.Checked := FNode.NoVisibleTimeCanShowEffect;
    MemoMain.Lines.Assign(FNode.PlanJumpTable);
  end
  else if IsPopupBackClass(cls) then
    ChkVisible.Checked := FNode.Visible
  else if SameText(cls, 'Introduce') then
    EdSymbol.Text := LclText(FNode.IntroduceNode);
end;

procedure TItemEditorDialog.LoadTaskValues;
begin
  EdID.Text := IntToStr(FTask.ID);
  EdClass.Text := LclText(FTask.Cls);
  EdSymbol.Text := LclText(FTask.Flag);
  EdText.Text := LclText(FTask.Name);
  EdDetail.Text := LclText(FTask.StateInformation);
  EdF1.Text := FloatToStr(FTask.TriggerCycle);
  EdF2.Text := FloatToStr(FTask.UsedTime);
  EdF3.Text := ''; EdF4.Text := '';
  ChkVisible.Checked := FTask.Visible;
  ChkTaskExtracted.Checked := FTask.Extracted;
  ChkTaskSilence.Checked := FTask.Silence;
  ChkTaskOpened.Checked := FTask.StateOpened;
  ChkTaskFinished.Checked := FTask.StateFinished;
  ChkTaskTimer.Checked := FTask.EnabledTimer;
  MemoMain.Text := LclText(FTask.Text);
  MemoDetail.Lines.Assign(FTask.Description);
end;

procedure TItemEditorDialog.LoadNumberValues;
begin
  EdSymbol.Text := LclText(FNumber.SymbolName);
  EdText.Text := LclText(FNumber.Name);
  EdF1.Text := VarToStr(FNumber.Origin);
  EdF2.Text := VarToStr(FNumber.Current);
  EdF3.Text := ''; EdF4.Text := '';
  MemoMain.Text := LclText(FNumber.Description);
  MemoDetail.Text := LclText(FNumber.DetailDescription);
end;

procedure TItemEditorDialog.BindNode(ANode: TV2Node; const ADesc: string);
begin
  FKind := ikNode;
  FNode := ANode; FTask := nil; FNumber := nil; FUnit := nil; FScript := nil;
  FLoading := True;
  TimerLint.Enabled := False;
  try
    if ANode = nil then Exit;
    FScript := ANode.Script;
    ConfigureNode;
    LoadNodeValues;
    LoadScriptFields;
    UpdateKindVisuals;
    SetModified(False);
    SetSyntaxStatus('语法状态：尚未检查', 0);
    LblDialogStatus.Caption := '已载入节点属性；修改后点击“应用”或“确定”。';
  finally
    FLoading := False;
  end;
end;

procedure TItemEditorDialog.BindTask(ATask: TV2Task; const ADesc: string);
begin
  FKind := ikTask;
  FNode := nil; FTask := ATask; FNumber := nil; FUnit := nil; FScript := nil;
  FLoading := True;
  TimerLint.Enabled := False;
  try
    if ATask = nil then Exit;
    FScript := ATask.Script;
    ConfigureTask;
    LoadTaskValues;
    LoadScriptFields;
    UpdateKindVisuals;
    SetModified(False);
    SetSyntaxStatus('语法状态：尚未检查', 0);
    LblDialogStatus.Caption := '已载入任务属性；修改后点击“应用”或“确定”。';
  finally
    FLoading := False;
  end;
end;

procedure TItemEditorDialog.BindNumber(ANumber: TV2Number; const ADesc: string);
begin
  FKind := ikNumber;
  FNode := nil; FTask := nil; FNumber := ANumber; FUnit := nil; FScript := nil;
  FLoading := True;
  TimerLint.Enabled := False;
  try
    if ANumber = nil then Exit;
    FScript := ANumber.Script;
    ConfigureNumber;
    LoadNumberValues;
    LoadScriptFields;
    UpdateKindVisuals;
    SetModified(False);
    SetSyntaxStatus('语法状态：尚未检查', 0);
    LblDialogStatus.Caption := '已载入数值模块属性；修改后点击“应用”或“确定”。';
  finally
    FLoading := False;
  end;
end;

procedure TItemEditorDialog.BindScriptUnit(AUnit: TV2ScriptUnit; const ADesc: string);
begin
  FKind := ikScriptUnit;
  FNode := nil; FTask := nil; FNumber := nil; FUnit := AUnit; FScript := nil;
  FLoading := True;
  TimerLint.Enabled := False;
  try
    if AUnit = nil then Exit;
    ConfigureScriptUnit;
    EdText.Text := LclText(AUnit.Name);
    EditorScript.Lines.Assign(AUnit.Source);
    EditorScript.ReadOnly := False;
    UpdateKindVisuals;
    SetModified(False);
    SetSyntaxStatus('语法状态：尚未检查', 0);
    LblDialogStatus.Caption := '已载入脚本库单元；右侧编辑器支持高亮、补全与语法检测。';
  finally
    FLoading := False;
  end;
end;

procedure TItemEditorDialog.SetProjectContext(AProject: TV2Project);
var
  i, j: Integer;
  sym, detail, unitName: string;
  n: TV2Number;
  u: TV2ScriptUnit;

  procedure AddNodeSymbols(N: TV2Node);
  var
    k: Integer;
  begin
    if N = nil then Exit;
    sym := 'Node_' + IntToStr(N.ID);
    detail := '上下文节点：' + string(N.Text);
    FProjectSymbols.Add(sym + #9'工程'#9 + detail);
    for k := 0 to N.Children.Count - 1 do
      AddNodeSymbols(TV2Node(N.Children[k]));
  end;

  procedure AddTaskSymbols(ATask: TV2Task);
  var
    k: Integer;
  begin
    if ATask = nil then Exit;
    sym := string(ATask.Name);
    if sym <> '' then
    begin
      if not SameText(Copy(sym, 1, 2), 'T_') then
        sym := 'T_' + sym;
      detail := string(ATask.Text);
      if Pos(#10, detail) > 0 then detail := Copy(detail, 1, Pos(#10, detail) - 1);
      FProjectSymbols.Add(sym + #9'任务'#9 + detail);
    end;
    if ATask.Children <> nil then
      for k := 0 to ATask.Children.Count - 1 do
        AddTaskSymbols(TV2Task(ATask.Children[k]));
  end;

begin
  FProjectSymbols.Clear;
  FProjectUnits.Clear;
  if AProject = nil then Exit;
  AddNodeSymbols(AProject.Root);
  for i := 0 to AProject.Numbers.Count - 1 do
  begin
    n := TV2Number(AProject.Numbers[i]);
    sym := string(n.SymbolName);
    if sym = '' then sym := string(n.Name);
    if not SameText(Copy(sym, 1, 3), 'NM_') then sym := 'NM_' + sym;
    detail := string(n.Name);
    if string(n.Description) <> '' then
      detail := detail + ' · ' + string(n.Description);
    FProjectSymbols.Add(sym + #9'数值'#9 + detail);
  end;
  AddTaskSymbols(AProject.TaskRoot);
  for i := 0 to AProject.ScriptUnits.Count - 1 do
  begin
    u := TV2ScriptUnit(AProject.ScriptUnits[i]);
    unitName := string(u.Name);
    if unitName = '' then Continue;
    FProjectUnits.Add(unitName);
    FProjectSymbols.Add(unitName + #9'脚本库'#9'项目脚本库单元');
  end;
  for j := FProjectUnits.Count - 1 downto 0 do
    if SameText(FProjectUnits[j], 'Game') then
      FProjectUnits.Delete(j);
end;

procedure TItemEditorDialog.SetProjectSymbols(ASymbols: TStrings);
begin
  if ASymbols <> nil then
  begin
    FProjectSymbols.Text := ASymbols.Text;
  end;
end;

procedure TItemEditorDialog.FocusScript;
begin
  EditorScript.SetFocus;
end;

function TItemEditorDialog.ApplyEdits: Boolean;
var
  cls: string;
  d: Double;
begin
  Result := False;
  try
    case FKind of
      ikNode:
        begin
          if FNode = nil then Exit(True);
          cls := string(FNode.Cls);
          FNode.ID := StrToIntDef(Trim(EdID.Text), FNode.ID);
          FNode.Expanded := ChkExpanded.Checked;
          FNode.Text := U8Text(EdText.Text);
          if SameText(cls, 'Root') then
            FNode.Entry := U8Text(EdSymbol.Text)
          else if SameText(cls, 'Interactive') then
          begin
            FNode.ActiveOriginTextIndex := StrToIntDef(Trim(EdF1.Text), -1);
            FNode.OriginText.Assign(MemoMain.Lines);
            FNode.VisibledTitle := ChkVisibledTitle.Checked;
            FNode.PrintTriggerInfo := ChkPrintTrigger.Checked;
          end
          else if SameText(cls, 'InteractiveSub') then
          begin
            FNode.Detail := U8Text(EdDetail.Text);
            FNode.Jump := U8Text(EdF1.Text);
            FNode.LinkTaskProgress := StrToIntDef(Trim(EdF2.Text), -1);
            FNode.ActivePlanIndex := StrToIntDef(Trim(EdF3.Text), -1);
            FNode.Visible := ChkVisible.Checked;
            FNode.UsesPopupJump := ChkUsesPopupJump.Checked;
            FNode.UsedPlanJump := ChkUsedPlanJump.Checked;
            FNode.NoVisibleTimeCanShowEffect := ChkNoVisibleEffect.Checked;
            FNode.PlanJumpTable.Assign(MemoMain.Lines);
          end
          else if IsPopupBackClass(cls) then
            FNode.Visible := ChkVisible.Checked
          else if SameText(cls, 'Introduce') then
            FNode.IntroduceNode := U8Text(EdSymbol.Text);
          if FScript <> nil then
          begin
            FScript.Active := ChkScriptActive.Checked;
            FScript.SymbolName := U8Text(EdScriptSymbol.Text);
            FScript.UsedSymbolName := Trim(EdScriptSymbol.Text) <> '';
            FScript.Code.Assign(EditorScript.Lines);
          end;
        end;
      ikTask:
        begin
          if FTask = nil then Exit(True);
          FTask.ID := StrToIntDef(Trim(EdID.Text), FTask.ID);
          FTask.Name := U8Text(EdText.Text);
          FTask.Flag := U8Text(EdSymbol.Text);
          FTask.StateInformation := U8Text(EdDetail.Text);
          if TryStrToFloat(Trim(EdF1.Text), d) then FTask.TriggerCycle := d;
          if TryStrToFloat(Trim(EdF2.Text), d) then FTask.UsedTime := d;
          FTask.Visible := ChkVisible.Checked;
          FTask.Extracted := ChkTaskExtracted.Checked;
          FTask.Silence := ChkTaskSilence.Checked;
          FTask.StateOpened := ChkTaskOpened.Checked;
          FTask.StateFinished := ChkTaskFinished.Checked;
          FTask.EnabledTimer := ChkTaskTimer.Checked;
          FTask.Text := U8Text(MemoMain.Text);
          FTask.Description.Assign(MemoDetail.Lines);
          if FScript <> nil then
          begin
            FScript.Active := ChkScriptActive.Checked;
            FScript.SymbolName := U8Text(EdScriptSymbol.Text);
            FScript.UsedSymbolName := Trim(EdScriptSymbol.Text) <> '';
            FScript.Code.Assign(EditorScript.Lines);
          end;
        end;
      ikNumber:
        begin
          if FNumber = nil then Exit(True);
          FNumber.Name := U8Text(EdText.Text);
          FNumber.SymbolName := U8Text(EdSymbol.Text);
          FNumber.Origin := VariantFromDialogText(EdF1.Text, FNumber.Origin);
          FNumber.Current := VariantFromDialogText(EdF2.Text, FNumber.Current);
          FNumber.Description := U8Text(MemoMain.Text);
          FNumber.DetailDescription := U8Text(MemoDetail.Text);
          if FScript <> nil then
          begin
            FScript.Active := ChkScriptActive.Checked;
            FScript.SymbolName := U8Text(EdScriptSymbol.Text);
            FScript.UsedSymbolName := Trim(EdScriptSymbol.Text) <> '';
            FScript.Code.Assign(EditorScript.Lines);
          end;
        end;
      ikScriptUnit:
        begin
          if FUnit = nil then Exit(True);
          FUnit.Name := U8Text(EdText.Text);
          FUnit.Source.Assign(EditorScript.Lines);
        end;
    end;
    SetModified(False);
    LblDialogStatus.Caption := '已应用到内存模型（尚未保存到磁盘）。';
    if Assigned(FOnChanged) then
      FOnChanged(Self);
    Result := True;
  except
    on E: Exception do
    begin
      LblDialogStatus.Caption := '应用失败：' + E.Message;
      ShowMessage('应用修改失败：' + E.Message);
      Result := False;
    end;
  end;
end;

procedure TItemEditorDialog.BtnApplyClick(Sender: TObject);
begin
  ApplyEdits;
end;

procedure TItemEditorDialog.BtnOKClick(Sender: TObject);
begin
  if ApplyEdits then
    Close;
end;

procedure TItemEditorDialog.BtnCancelClick(Sender: TObject);
begin
  Close;
end;

procedure TItemEditorDialog.BtnExpandScriptClick(Sender: TObject);
begin
  FocusScript;
end;

procedure TItemEditorDialog.BtnCompletionClick(Sender: TObject);
begin
  ShowScriptCompletion;
end;

procedure TItemEditorDialog.BtnCheckSyntaxClick(Sender: TObject);
begin
  CheckScriptSyntax(True);
end;

initialization
  RegisterClass(TSynEdit);
  RegisterClass(TSynFreePascalSyn);
end.