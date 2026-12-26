unit zcontext_editor.itemdialog;

{ Modal property and script editor for the TreeView based zContext editor.
  Layout lives in zcontext_editor.itemdialog.lfm. The dialog edits the active
  v2 model object in place when Apply/OK is pressed. }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Variants, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls,
  Z.ContextEngine.V2, Z.ContextEditor.Core;

type
  TItemEditorKind = (ikNode, ikTask, ikNumber, ikScriptUnit);

  TItemEditorDialog = class(TForm)
    BarTop: TPanel;
    LblKind: TLabel;
    LblModified: TLabel;
    PanelBottom: TPanel;
    BtnOK: TButton;
    BtnCancel: TButton;
    BtnApply: TButton;
    BtnExpandScript: TButton;
    LblDialogStatus: TLabel;
    PanelProps: TPanel;
    PropScroll: TScrollBox;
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
    ChkScriptActive: TCheckBox;
    LblScriptSymbol: TLabel;
    EdScriptSymbol: TEdit;
    LblScriptNote: TLabel;
    MemoScript: TMemo;

    procedure FormCreate(Sender: TObject);
    procedure ControlChanged(Sender: TObject);
    procedure BtnOKClick(Sender: TObject);
    procedure BtnApplyClick(Sender: TObject);
    procedure BtnCancelClick(Sender: TObject);
    procedure BtnExpandScriptClick(Sender: TObject);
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
    procedure HideAllOptional;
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
  public
    procedure BindNode(ANode: TV2Node; const ADesc: string = '');
    procedure BindTask(ATask: TV2Task; const ADesc: string = '');
    procedure BindNumber(ANumber: TV2Number; const ADesc: string = '');
    procedure BindScriptUnit(AUnit: TV2ScriptUnit; const ADesc: string = '');
    function ApplyEdits: Boolean;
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
  LblModified.Caption := '未修改';
  LblDialogStatus.Caption := '修改后点击 Apply 应用到内存，点击 OK 应用并关闭。';
end;

procedure TItemEditorDialog.SetModified(AValue: Boolean);
begin
  FModified := AValue;
  if FModified then
    LblModified.Caption := '已修改（尚未应用）'
  else
    LblModified.Caption := '未修改';
end;

procedure TItemEditorDialog.ControlChanged(Sender: TObject);
begin
  if FLoading then
    Exit;
  SetModified(True);
end;

procedure TItemEditorDialog.HideAllOptional;
begin
  LblID.Visible := False;
  EdID.Visible := False;
  LblClass.Visible := False;
  EdClass.Visible := False;
  ChkExpanded.Visible := False;
  LblSymbol.Visible := False;
  EdSymbol.Visible := False;
  LblText.Visible := False;
  EdText.Visible := False;
  LblDetail.Visible := False;
  EdDetail.Visible := False;
  LblF1.Visible := False;
  EdF1.Visible := False;
  LblF2.Visible := False;
  EdF2.Visible := False;
  LblF3.Visible := False;
  EdF3.Visible := False;
  LblF4.Visible := False;
  EdF4.Visible := False;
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
  LblMain.Visible := False;
  MemoMain.Visible := False;
  LblDetailMemo.Visible := False;
  MemoDetail.Visible := False;
end;

procedure TItemEditorDialog.SetRow(AIndex: Integer; const ALabel, AValue: string);
begin
  case AIndex of
    1:
      begin
        LblF1.Visible := True;
        EdF1.Visible := True;
        LblF1.Caption := ALabel;
        LblF1.Hint := ALabel;
        LblF1.ShowHint := True;
        EdF1.Text := AValue;
      end;
    2:
      begin
        LblF2.Visible := True;
        EdF2.Visible := True;
        LblF2.Caption := ALabel;
        LblF2.Hint := ALabel;
        LblF2.ShowHint := True;
        EdF2.Text := AValue;
      end;
    3:
      begin
        LblF3.Visible := True;
        EdF3.Visible := True;
        LblF3.Caption := ALabel;
        LblF3.Hint := ALabel;
        LblF3.ShowHint := True;
        EdF3.Text := AValue;
      end;
    4:
      begin
        LblF4.Visible := True;
        EdF4.Visible := True;
        LblF4.Caption := ALabel;
        LblF4.Hint := ALabel;
        LblF4.ShowHint := True;
        EdF4.Text := AValue;
      end;
  end;
end;

procedure TItemEditorDialog.ConfigureNode;
var
  cls: string;
begin
  HideAllOptional;
  cls := string(FNode.Cls);
  LblID.Visible := True;
  EdID.Visible := True;
  LblClass.Visible := True;
  EdClass.Visible := True;
  ChkExpanded.Visible := True;
  LblText.Visible := True;
  EdText.Visible := True;
  LblText.Caption := '文本 Text';

  if SameText(cls, 'Root') then
  begin
    LblSymbol.Visible := True;
    EdSymbol.Visible := True;
    LblSymbol.Caption := '入口路径 Entry';
    LblSymbol.Hint := 'Root 节点的默认入口路径 (entry)';
    LblSymbol.ShowHint := True;
  end
  else if SameText(cls, 'Interactive') then
  begin
    LblText.Caption := '章节标题 Text';
    SetRow(1, '可见文本索引 ActiveOriginTextIndex', '');
    ChkVisibledTitle.Visible := True;
    ChkPrintTrigger.Visible := True;
    LblMain.Visible := True;
    LblMain.Caption := '正文 OriginText（每行一条）';
    MemoMain.Visible := True;
  end
  else if SameText(cls, 'InteractiveSub') then
  begin
    LblDetail.Visible := True;
    EdDetail.Visible := True;
    LblDetail.Caption := '详情 Detail';
    SetRow(1, '跳转路径 Jump', '');
    SetRow(2, '关联任务进度 ID', '');
    SetRow(3, '计划跳转索引 ActivePlanIndex', '');
    ChkVisible.Visible := True;
    ChkUsesPopupJump.Visible := True;
    ChkUsedPlanJump.Visible := True;
    ChkNoVisibleEffect.Visible := True;
    LblMain.Visible := True;
    LblMain.Caption := '计划跳转表 PlanJumpTable（每行一条）';
    MemoMain.Visible := True;
  end
  else if SameText(cls, 'InteractivePopupBack') then
  begin
    ChkVisible.Visible := True;
  end
  else if SameText(cls, 'Introduce') then
  begin
    LblSymbol.Visible := True;
    EdSymbol.Visible := True;
    LblSymbol.Caption := '引导目标 introduceNode';
    LblSymbol.Hint := '引导节点跳转目标路径 (introduceNode)';
    LblSymbol.ShowHint := True;
  end;
end;

procedure TItemEditorDialog.ConfigureTask;
begin
  HideAllOptional;
  LblID.Visible := True;
  EdID.Visible := True;
  LblClass.Visible := True;
  EdClass.Visible := True;
  LblSymbol.Visible := True;
  EdSymbol.Visible := True;
  LblSymbol.Caption := '标记 Flag';
  LblText.Visible := True;
  EdText.Visible := True;
  LblText.Caption := '任务名称 Name';
  LblDetail.Visible := True;
  EdDetail.Visible := True;
  LblDetail.Caption := '状态信息 StateInformation';
  SetRow(1, '计时周期 TriggerCycle', '');
  SetRow(2, '已用时间 UsedTime', '');
  ChkVisible.Visible := True;
  ChkTaskExtracted.Visible := True;
  ChkTaskSilence.Visible := True;
  ChkTaskOpened.Visible := True;
  ChkTaskFinished.Visible := True;
  ChkTaskTimer.Visible := True;
  LblMain.Visible := True;
  LblMain.Caption := '任务文本 Text（可多行）';
  MemoMain.Visible := True;
  LblDetailMemo.Visible := True;
  LblDetailMemo.Caption := '描述 Description（每行一条）';
  MemoDetail.Visible := True;
end;

procedure TItemEditorDialog.ConfigureNumber;
begin
  HideAllOptional;
  LblSymbol.Visible := True;
  EdSymbol.Visible := True;
  LblSymbol.Caption := '符号名 SymbolName';
  LblText.Visible := True;
  EdText.Visible := True;
  LblText.Caption := '显示名称 Name';
  SetRow(1, '初值 Origin', '');
  SetRow(2, '当前值 Current', '');
  LblMain.Visible := True;
  LblMain.Caption := '说明 Description';
  MemoMain.Visible := True;
  LblDetailMemo.Visible := True;
  LblDetailMemo.Caption := '详细说明 DetailDescription';
  MemoDetail.Visible := True;
end;

procedure TItemEditorDialog.ConfigureScriptUnit;
begin
  HideAllOptional;
  PanelProps.Visible := True;
  SplitterProps.Visible := True;
  PanelScript.Visible := True;
  MemoScript.Visible := True;
  LblScriptNote.Visible := True;
  LblText.Visible := True;
  EdText.Visible := True;
  LblText.Caption := '脚本库单元名称 Name';
  ChkScriptActive.Visible := False;
  LblScriptSymbol.Visible := False;
  EdScriptSymbol.Visible := False;
  LblScriptNote.Caption := '脚本库单元源码（Z.PascalScript）：在右侧直接编辑单元实现，保存后随工程写入 project.json。';
end;

procedure TItemEditorDialog.LoadScriptFields;
begin
  ChkScriptActive.Visible := FScript <> nil;
  LblScriptSymbol.Visible := FScript <> nil;
  EdScriptSymbol.Visible := FScript <> nil;
  LblScriptNote.Visible := True;
  MemoScript.Visible := True;
  if FScript <> nil then
  begin
    ChkScriptActive.Checked := FScript.Active;
    EdScriptSymbol.Text := LclText(FScript.SymbolName);
    MemoScript.Lines.Assign(FScript.Code);
  end;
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
  EdF1.Text := '';
  EdF2.Text := '';
  EdF3.Text := '';
  EdF4.Text := '';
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
  else if SameText(cls, 'InteractivePopupBack') then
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
  EdF3.Text := '';
  EdF4.Text := '';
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
  EdF3.Text := '';
  EdF4.Text := '';
  MemoMain.Text := LclText(FNumber.Description);
  MemoDetail.Text := LclText(FNumber.DetailDescription);
end;

procedure TItemEditorDialog.BindNode(ANode: TV2Node; const ADesc: string);
begin
  FKind := ikNode;
  FNode := ANode;
  FTask := nil;
  FNumber := nil;
  FUnit := nil;
  FScript := nil;
  FLoading := True;
  try
    if ANode = nil then
      Exit;
    FScript := ANode.Script;
    LblKind.Caption := '剧情节点编辑器 · ' + ADesc;
    ConfigureNode;
    LoadNodeValues;
    LoadScriptFields;
    if FScriptExpanded then
    begin
      PanelProps.Visible := False;
      SplitterProps.Visible := False;
      BtnExpandScript.Caption := '返回属性编辑';
    end
    else
    begin
      PanelProps.Visible := True;
      SplitterProps.Visible := True;
      BtnExpandScript.Caption := '展开脚本编辑';
    end;
    SetModified(False);
  finally
    FLoading := False;
  end;
end;

procedure TItemEditorDialog.BindTask(ATask: TV2Task; const ADesc: string);
begin
  FKind := ikTask;
  FNode := nil;
  FTask := ATask;
  FNumber := nil;
  FUnit := nil;
  FScript := nil;
  FLoading := True;
  try
    if ATask = nil then
      Exit;
    FScript := ATask.Script;
    LblKind.Caption := '任务编辑器 · ' + ADesc;
    ConfigureTask;
    LoadTaskValues;
    LoadScriptFields;
    if FScriptExpanded then
    begin
      PanelProps.Visible := False;
      SplitterProps.Visible := False;
      BtnExpandScript.Caption := '返回属性编辑';
    end
    else
    begin
      PanelProps.Visible := True;
      SplitterProps.Visible := True;
      BtnExpandScript.Caption := '展开脚本编辑';
    end;
    SetModified(False);
  finally
    FLoading := False;
  end;
end;

procedure TItemEditorDialog.BindNumber(ANumber: TV2Number; const ADesc: string);
begin
  FKind := ikNumber;
  FNode := nil;
  FTask := nil;
  FNumber := ANumber;
  FUnit := nil;
  FScript := nil;
  FLoading := True;
  try
    if ANumber = nil then
      Exit;
    FScript := ANumber.Script;
    LblKind.Caption := '数值模块编辑器 · ' + ADesc;
    ConfigureNumber;
    LoadNumberValues;
    LoadScriptFields;
    if FScriptExpanded then
    begin
      PanelProps.Visible := False;
      SplitterProps.Visible := False;
      BtnExpandScript.Caption := '返回属性编辑';
    end
    else
    begin
      PanelProps.Visible := True;
      SplitterProps.Visible := True;
      BtnExpandScript.Caption := '展开脚本编辑';
    end;
    SetModified(False);
  finally
    FLoading := False;
  end;
end;

procedure TItemEditorDialog.BindScriptUnit(AUnit: TV2ScriptUnit; const ADesc: string);
begin
  FKind := ikScriptUnit;
  FNode := nil;
  FTask := nil;
  FNumber := nil;
  FUnit := AUnit;
  FScript := nil;
  FLoading := True;
  try
    if AUnit = nil then
      Exit;
    LblKind.Caption := '脚本库单元编辑器 · ' + ADesc;
    ConfigureScriptUnit;
    EdText.Text := LclText(AUnit.Name);
    MemoScript.Lines.Assign(AUnit.Source);
    SetModified(False);
  finally
    FLoading := False;
  end;
end;

function TItemEditorDialog.ApplyEdits: Boolean;
var
  cls: string;
  d: Double;
begin
  Result := False;
  try
    if FNode = nil then
      cls := ''; // silence compiler for optional branches
    case FKind of
      ikNode:
        begin
          if FNode = nil then
            Exit(True);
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
          else if SameText(cls, 'InteractivePopupBack') then
            FNode.Visible := ChkVisible.Checked
          else if SameText(cls, 'Introduce') then
            FNode.IntroduceNode := U8Text(EdSymbol.Text);
          if FScript <> nil then
          begin
            FScript.Active := ChkScriptActive.Checked;
            FScript.SymbolName := U8Text(EdScriptSymbol.Text);
            FScript.UsedSymbolName := Trim(EdScriptSymbol.Text) <> '';
            FScript.Code.Assign(MemoScript.Lines);
          end;
        end;

      ikTask:
        begin
          if FTask = nil then
            Exit(True);
          FTask.ID := StrToIntDef(Trim(EdID.Text), FTask.ID);
          FTask.Name := U8Text(EdText.Text);
          FTask.Flag := U8Text(EdSymbol.Text);
          FTask.StateInformation := U8Text(EdDetail.Text);
          if TryStrToFloat(Trim(EdF1.Text), d) then
            FTask.TriggerCycle := d;
          if TryStrToFloat(Trim(EdF2.Text), d) then
            FTask.UsedTime := d;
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
            FScript.Code.Assign(MemoScript.Lines);
          end;
        end;

      ikNumber:
        begin
          if FNumber = nil then
            Exit(True);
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
            FScript.Code.Assign(MemoScript.Lines);
          end;
        end;

      ikScriptUnit:
        begin
          if FUnit = nil then
            Exit(True);
          FUnit.Name := U8Text(EdText.Text);
          FUnit.Source.Assign(MemoScript.Lines);
        end;
    end;
    SetModified(False);
    LblDialogStatus.Caption := '已应用到内存模型（尚未保存到磁盘）';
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
  if FModified and (MessageDlg('有尚未应用到内存的修改，确定放弃？', mtConfirmation,
    [mbYes, mbNo], 0) <> mrYes) then
    Exit;
  ModalResult := mrCancel;
end;

procedure TItemEditorDialog.BtnExpandScriptClick(Sender: TObject);
begin
  FScriptExpanded := not FScriptExpanded;
  if FKind = ikScriptUnit then
    Exit;
  PanelProps.Visible := not FScriptExpanded;
  SplitterProps.Visible := not FScriptExpanded;
  if FScriptExpanded then
    BtnExpandScript.Caption := '返回属性编辑'
  else
    BtnExpandScript.Caption := '展开脚本编辑';
end;

end.