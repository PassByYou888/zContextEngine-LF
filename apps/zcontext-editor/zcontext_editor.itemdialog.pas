unit zcontext_editor.itemdialog;

{ 旧 TextGame 风格的模态属性/脚本编辑弹窗。
  布局全部在 zcontext_editor.itemdialog.lfm 中声明；本单元负责绑定模型、
  属性回写、中文界面、主题、属性重排和 PascalScript 语法检查。 }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Variants, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, LCLType,
  Z.ContextEngine.V2, Z.ContextEditor.Core,
  zcontext_editor.visuals, zcontext_editor.pascaledit, zcontext_editor.scriptcheck,
  zcontext_editor.controls;

type
  TItemEditorKind = (ikNode, ikTask, ikNumber, ikScriptUnit);

  TItemEditorDialog = class(TForm)
    PanelHeader: TPanel;
    PanelHeaderAccent: TPanel;
    PnlDlgBadge: TPanel;
    LblDlgBadge: TLabel;
    LblDialogTitle: TLabel;
    LblDialogSubtitle: TLabel;
    LblDialogMeta: TLabel;
    PnlModified: TPanel;
    LblModified: TLabel;
    PanelFooter: TPanel;
    LblDialogStatus: TLabel;
    BtnExpandScript: TZButton;
    BtnApply: TZButton;
    BtnCancel: TZButton;
    BtnOK: TZButton;
    PanelProps: TPanel;
    PanelPropsHeader: TPanel;
    LblPropsHeader: TLabel;
    ScrollProps: TScrollBox;
    LblID: TLabel;
    EdID: TEdit;
    LblClass: TLabel;
    EdClass: TEdit;
    ChkExpanded: TZCheckBox;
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
    ChkVisibledTitle: TZCheckBox;
    ChkPrintTrigger: TZCheckBox;
    ChkVisible: TZCheckBox;
    ChkUsesPopupJump: TZCheckBox;
    ChkUsedPlanJump: TZCheckBox;
    ChkNoVisibleEffect: TZCheckBox;
    ChkTaskExtracted: TZCheckBox;
    ChkTaskSilence: TZCheckBox;
    ChkTaskOpened: TZCheckBox;
    ChkTaskFinished: TZCheckBox;
    ChkTaskTimer: TZCheckBox;
    LblMain: TLabel;
    MemoMain: TMemo;
    LblDetailMemo: TLabel;
    MemoDetail: TMemo;
    SplitterProps: TSplitter;
    PanelScript: TPanel;
    PanelScriptHeader: TPanel;
    LblScriptTitle: TLabel;
    ChkScriptActive: TZCheckBox;
    LblScriptSymbol: TLabel;
    EdScriptSymbol: TEdit;
    LblScriptNote: TLabel;
    BtnCompletion: TZButton;
    BtnCheckSyntax: TZButton;
    PanelScriptStatus: TPanel;
    LblScriptStatus: TLabel;
    EditorScript: TPascalEditor;
    TimerLint: TTimer;

    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure ControlChanged(Sender: TObject);
    procedure EditorScriptChange(Sender: TObject);
    procedure EditorScriptCaretChanged(Sender: TObject);
    procedure BtnOKClick(Sender: TObject);
    procedure BtnApplyClick(Sender: TObject);
    procedure BtnCancelClick(Sender: TObject);
    procedure BtnExpandScriptClick(Sender: TObject);
    procedure BtnCompletionClick(Sender: TObject);
    procedure BtnCheckSyntaxClick(Sender: TObject);
    procedure TimerLintTimer(Sender: TObject);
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
    procedure SetDarkTheme(AValue: Boolean);
    procedure ApplyTheme;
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
    function RunSyntaxCheck(AShowMessage: Boolean): Boolean;
  public
    procedure SetProjectContext(AProject: TV2Project);
    procedure SetProjectSymbols(ASymbols: TStrings);
    procedure BindNode(ANode: TV2Node; const ADesc: string = '');
    procedure BindTask(ATask: TV2Task; const ADesc: string = '');
    procedure BindNumber(ANumber: TV2Number; const ADesc: string = '');
    procedure BindScriptUnit(AUnit: TV2ScriptUnit; const ADesc: string = '');
    function ApplyEdits: Boolean;
    function CheckScriptSyntax(AShowMessage: Boolean = False): Boolean;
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
  FScriptExpanded := False;
  FScriptUnitMode := False;
  FDarkTheme := False;
  FLastLintOk := True;
  FProjectSymbols := TStringList.Create;
  FProjectUnits := TStringList.Create;
  TimerLint.Enabled := False;
  KeyPreview := True;
  OnResize := FormResize;
  OnShow := FormShow;
  EditorScript.Font.Name := 'Consolas';
  EditorScript.Font.Height := -15;
  ApplyTheme;
  ApplyModifiedStyle;
  SetSyntaxStatus('语法状态：尚未检查', 0);
  LblDialogStatus.Caption := '修改后点击“应用”写入内存，点击“确定”应用并关闭。';
end;

procedure TItemEditorDialog.FormDestroy(Sender: TObject);
begin
  FProjectUnits.Free;
  FProjectSymbols.Free;
end;

procedure TItemEditorDialog.FormShow(Sender: TObject);
begin
  ApplyNativeTitleBarDark(Self, FDarkTheme);
  if FScriptExpanded and EditorScript.Visible then
  begin
    ActiveControl := EditorScript;
    EditorScript.FocusEditor;
  end;
  if Trim(EditorScript.SourceText) <> '' then
    ScheduleLint;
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
    EditorScript.FocusEditor;
    EditorScript.ShowCompletion(False);
    Key := 0;
  end;
end;

procedure ThemeCustomIn(AParent: TWinControl; ADark: Boolean);
var
  i: Integer;
  c: TControl;
begin
  if AParent = nil then Exit;
  for i := 0 to AParent.ControlCount - 1 do
  begin
    c := AParent.Controls[i];
    if c is TZButton then
    begin
      TZButton(c).DarkTheme := ADark;
      c.Invalidate;
    end
    else if c is TZCheckBox then
    begin
      TZCheckBox(c).DarkTheme := ADark;
      c.Invalidate;
    end;
    if c is TWinControl then
      ThemeCustomIn(TWinControl(c), ADark);
  end;
end;

procedure TItemEditorDialog.SetDarkTheme(AValue: Boolean);
begin
  if FDarkTheme = AValue then Exit;
  FDarkTheme := AValue;
  ApplyTheme;
  if HandleAllocated then
    ApplyNativeTitleBarDark(Self, FDarkTheme);
end;

procedure TItemEditorDialog.ApplyTheme;
var
  P: TEditorPalette;
  i: Integer;
  c: TControl;
  inputBg: TColor;
begin
  P := MakeEditorPalette(FDarkTheme);
  inputBg := P.SurfaceAlt;
  Color := P.Bg;
  PanelHeader.Color := P.Surface;
  PanelHeaderAccent.Color := P.Accent;
  LblDialogTitle.Font.Color := P.Text;
  LblDialogSubtitle.Font.Color := P.TextMuted;
  LblDialogMeta.Font.Color := P.TextMuted;
  PanelFooter.Color := P.Surface;
  LblDialogStatus.Font.Color := P.TextMuted;
  PanelProps.Color := P.Surface;
  PanelPropsHeader.Color := P.SurfaceAlt;
  LblPropsHeader.Font.Color := P.Text;
  ScrollProps.Color := P.Surface;
  PanelScript.Color := P.Surface;
  PanelScriptHeader.Color := P.SurfaceAlt;
  LblScriptTitle.Font.Color := P.Text;
  LblScriptNote.Font.Color := P.TextMuted;
  LblScriptSymbol.Font.Color := P.TextMuted;
  EdScriptSymbol.BorderStyle := bsNone;
  EdScriptSymbol.Color := inputBg;
  EdScriptSymbol.Font.Color := P.Text;
  PanelScriptStatus.Color := P.SurfaceAlt;
  LblScriptStatus.Font.Color := P.TextMuted;
  for i := 0 to ScrollProps.ControlCount - 1 do
  begin
    c := ScrollProps.Controls[i];
    if c is TLabel then
      TLabel(c).Font.Color := P.TextMuted
    else if c is TEdit then
    begin
      TEdit(c).BorderStyle := bsNone;
      TEdit(c).Color := inputBg;
      TEdit(c).Font.Color := P.Text;
      if TEdit(c).ReadOnly then
        TEdit(c).Color := P.SurfaceAlt;
    end
    else if c is TMemo then
    begin
      TMemo(c).BorderStyle := bsNone;
      TMemo(c).Color := inputBg;
      TMemo(c).Font.Color := P.Text;
    end
    else if c is TZCheckBox then
    begin
      TZCheckBox(c).Font.Color := P.Text;
      TZCheckBox(c).Color := P.Surface;
    end;
  end;
  ChkScriptActive.Font.Color := P.Text;
  ChkScriptActive.Color := PanelScript.Color;
  PnlModified.Color := P.SurfaceAlt;
  ThemeCustomIn(Self, FDarkTheme);
  EditorScript.DarkTheme := FDarkTheme;
  UpdateKindVisuals;
  ApplyModifiedStyle;
  Invalidate;
end;
procedure TItemEditorDialog.ApplyModifiedStyle;
var
  P: TEditorPalette;
begin
  P := MakeEditorPalette(FDarkTheme);
  if FModified then
  begin
    PnlModified.Color := P.WarningSoft;
    LblModified.Font.Color := P.Warning;
  end
  else
  begin
    PnlModified.Color := P.SurfaceAlt;
    LblModified.Font.Color := P.TextMuted;
  end;
end;

procedure TItemEditorDialog.SetSyntaxStatus(const AText: string; AState: Integer);
var
  P: TEditorPalette;
begin
  P := MakeEditorPalette(FDarkTheme);
  LblScriptStatus.Caption := AText;
  case AState of
    1: LblScriptStatus.Font.Color := P.Success;
    2: LblScriptStatus.Font.Color := P.Danger;
    3: LblScriptStatus.Font.Color := P.Warning;
  else
    LblScriptStatus.Font.Color := P.TextMuted;
  end;
end;

procedure TItemEditorDialog.UpdateKindVisuals;
var
  P: TEditorPalette;
  cls: string;
  badge: string;
  color: TColor;
begin
  P := MakeEditorPalette(FDarkTheme);
  badge := '文';
  color := P.Accent;
  case FKind of
    ikNode:
      begin
        if FNode <> nil then
        begin
          cls := string(FNode.Cls);
          badge := TypeClassBadge(cls);
          color := TypeClassColor(cls);
        end
        else
        begin
          badge := '节';
          color := P.Accent;
        end;
      end;
    ikTask:
      begin
        badge := '任';
        color := RGBColor(13, 148, 136);
        if (FTask <> nil) and (Pos('CLOCK', UpperCase(string(FTask.Cls))) > 0) then
        begin
          badge := '时';
          color := RGBColor(37, 99, 235);
        end;
      end;
    ikNumber:
      begin
        badge := '数';
        color := RGBColor(234, 88, 12);
      end;
    ikScriptUnit:
      begin
        badge := '码';
        color := RGBColor(79, 70, 229);
      end;
  end;
  PnlDlgBadge.Color := color;
  LblDlgBadge.Caption := badge;
  LblDlgBadge.Font.Color := clWhite;
  PanelHeaderAccent.Color := color;
end;

procedure TItemEditorDialog.SetModified(AValue: Boolean);
begin
  FModified := AValue;
  if FModified then
    LblModified.Caption := '已修改 · 待应用'
  else
    LblModified.Caption := '未修改';
  ApplyModifiedStyle;
end;

procedure TItemEditorDialog.ControlChanged(Sender: TObject);
begin
  if FLoading then Exit;
  SetModified(True);
  LblDialogStatus.Caption := '属性已修改，尚未写入内存。';
  if (Sender = EditorScript) or (Sender = ChkScriptActive) or (Sender = EdScriptSymbol) or
     (FScriptUnitMode and (Sender = EdText)) then
    ScheduleLint;
end;

procedure TItemEditorDialog.EditorScriptChange(Sender: TObject);
begin
  if FLoading then Exit;
  SetModified(True);
  LblDialogStatus.Caption := '脚本已修改，尚未写入内存。';
  ScheduleLint;
end;

procedure TItemEditorDialog.EditorScriptCaretChanged(Sender: TObject);
begin
  // 光标移动时由编辑器自身绘制，不覆盖底部状态提示。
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
  RunSyntaxCheck(False);
end;

function TItemEditorDialog.RunSyntaxCheck(AShowMessage: Boolean): Boolean;
var
  kind: TZEditorScriptKind;
  report, firstPart, src, unitName, head: string;
begin
  src := EditorScript.SourceText;
  if Trim(src) = '' then
  begin
    EditorScript.ClearDiagnostics;
    FLastLintOk := True;
    SetSyntaxStatus('语法状态：脚本为空，不会随工程编译。', 0);
    if AShowMessage then
      MessageDlg('脚本为空，没有需要检查的内容。', mtInformation, [mbOK], 0);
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
  EditorScript.SetDiagnostics(report, Result);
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
    LblDialogStatus.Caption := '语法检测未通过，请修正脚本中标红的行。';
    if AShowMessage then
      MessageDlg('语法检测未通过：' + #13#10 + report, mtError, [mbOK], 0);
  end;
end;

function TItemEditorDialog.CheckScriptSyntax(AShowMessage: Boolean): Boolean;
begin
  TimerLint.Enabled := False;
  Result := RunSyntaxCheck(AShowMessage);
end;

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
    ALabel.Left := 18;
    ALabel.Top := y + 5;
    ALabel.Width := 150;
    AEdit.Left := 176;
    AEdit.Top := y + 1;
    AEdit.Width := innerW - 176;
    Inc(y, 40);
  end;

  procedure PlaceCheck(ACheck: TZCheckBox);
  begin
    if not ACheck.Visible then Exit;
    ACheck.Left := 18;
    ACheck.Top := y + 4;
    ACheck.Width := innerW - 36;
    Inc(y, 31);
  end;

  procedure PlaceMemo(ALabel: TLabel; AMemo: TMemo; AHeight: Integer);
  begin
    if not ALabel.Visible then Exit;
    ALabel.Left := 18;
    ALabel.Top := y + 2;
    ALabel.Width := innerW - 36;
    Inc(y, 28);
    AMemo.Left := 18;
    AMemo.Top := y;
    AMemo.Width := innerW - 24;
    AMemo.Height := AHeight;
    Inc(y, AHeight + 14);
  end;

begin
  if ScrollProps = nil then Exit;
  innerW := ScrollProps.Width - 28;
  if innerW < 420 then innerW := 420;
  y := 10;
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
  PlaceMemo(LblMain, MemoMain, 104);
  PlaceMemo(LblDetailMemo, MemoDetail, 78);
  ScrollProps.HorzScrollBar.Range := 480;
  ScrollProps.Invalidate;
end;

procedure TItemEditorDialog.ConfigureNode;
var
  cls: string;
begin
  HideAllOptional;
  FScriptUnitMode := False;
  BtnExpandScript.Visible := True;
  cls := string(FNode.Cls);
  LblDialogTitle.Caption := '节点属性编辑器';
  LblDialogSubtitle.Caption := '修改上下文文本、跳转关系与触发脚本；确定后应用到工程。';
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
    LblSymbol.Hint := '根节点的默认入口路径';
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
    LblSymbol.Hint := '引导节点跳转目标路径';
  end;
  LayoutProps;
end;

procedure TItemEditorDialog.ConfigureTask;
begin
  HideAllOptional;
  FScriptUnitMode := False;
  BtnExpandScript.Visible := True;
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
  BtnExpandScript.Visible := True;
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
  PanelProps.Visible := True;
  SplitterProps.Visible := True;
  PanelScript.Visible := True;
  LblDialogTitle.Caption := '脚本库单元编辑器';
  LblDialogSubtitle.Caption := '编辑项目脚本库单元；右侧为带语法高亮、补全与语法检测的 PascalScript 编辑器。';
  LblDialogMeta.Caption := '脚本库单元 · PascalScript';
  LblText.Visible := True; EdText.Visible := True;
  LblText.Left := 18; LblText.Width := 140; LblText.Top := 22; LblText.Caption := '脚本单元名称';
  EdText.Left := 166; EdText.Top := 18; EdText.Width := 310; EdText.Height := 28;
  ScrollProps.HorzScrollBar.Range := 480;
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
    EditorScript.SetLines(FScript.Code);
  end
  else
    EditorScript.SourceText := '';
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
    PanelProps.Visible := not FScriptExpanded;
    SplitterProps.Visible := not FScriptExpanded;
    if FScriptExpanded then
      BtnExpandScript.Caption := '返回属性编辑'
    else
      BtnExpandScript.Caption := '展开脚本编辑';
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
    PanelProps.Visible := not FScriptExpanded;
    SplitterProps.Visible := not FScriptExpanded;
    if FScriptExpanded then
      BtnExpandScript.Caption := '返回属性编辑'
    else
      BtnExpandScript.Caption := '展开脚本编辑';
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
    PanelProps.Visible := not FScriptExpanded;
    SplitterProps.Visible := not FScriptExpanded;
    if FScriptExpanded then
      BtnExpandScript.Caption := '返回属性编辑'
    else
      BtnExpandScript.Caption := '展开脚本编辑';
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
    EditorScript.SetLines(AUnit.Source);
    EditorScript.ReadOnly := False;
    UpdateKindVisuals;
    FScriptExpanded := True;
    PanelProps.Visible := True;
    SplitterProps.Visible := True;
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
  t: TV2Task;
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
    cur: TV2Task;
  begin
    if ATask = nil then Exit;
    cur := ATask;
    sym := string(cur.Name);
    if sym <> '' then
    begin
      if not SameText(Copy(sym, 1, 2), 'T_') then
        sym := 'T_' + sym;
      detail := string(cur.Text);
      if Pos(#10, detail) > 0 then detail := Copy(detail, 1, Pos(#10, detail) - 1);
      FProjectSymbols.Add(sym + #9'任务'#9 + detail);
    end;
    if cur.Children <> nil then
      for k := 0 to cur.Children.Count - 1 do
        AddTaskSymbols(TV2Task(cur.Children[k]));
  end;

begin
  FProjectSymbols.Clear;
  FProjectUnits.Clear;
  if AProject = nil then
  begin
    EditorScript.SetProjectSymbols(FProjectSymbols);
    Exit;
  end;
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
  EditorScript.SetProjectSymbols(FProjectSymbols);
end;

procedure TItemEditorDialog.SetProjectSymbols(ASymbols: TStrings);
begin
  if ASymbols <> nil then
    EditorScript.SetProjectSymbols(ASymbols);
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
            EditorScript.GetLines(FScript.Code);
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
            EditorScript.GetLines(FScript.Code);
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
            EditorScript.GetLines(FScript.Code);
          end;
        end;
      ikScriptUnit:
        begin
          if FUnit = nil then Exit(True);
          FUnit.Name := U8Text(EdText.Text);
          EditorScript.GetLines(FUnit.Source);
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
    ModalResult := mrOk;
end;

procedure TItemEditorDialog.BtnCancelClick(Sender: TObject);
begin
  if FModified and (MessageDlg('有尚未应用的修改，确定放弃？', mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  ModalResult := mrCancel;
end;

procedure TItemEditorDialog.BtnExpandScriptClick(Sender: TObject);
begin
  if FKind = ikScriptUnit then Exit;
  FScriptExpanded := not FScriptExpanded;
  PanelProps.Visible := not FScriptExpanded;
  SplitterProps.Visible := not FScriptExpanded;
  if FScriptExpanded then
  begin
    BtnExpandScript.Caption := '返回属性编辑';
    EditorScript.FocusEditor;
  end
  else
  begin
    BtnExpandScript.Caption := '展开脚本编辑';
  end;
end;

procedure TItemEditorDialog.BtnCompletionClick(Sender: TObject);
begin
  EditorScript.FocusEditor;
  EditorScript.ShowCompletion(False);
end;

procedure TItemEditorDialog.BtnCheckSyntaxClick(Sender: TObject);
begin
  RunSyntaxCheck(True);
end;

end.