unit zcontext_editor.main;

{ zContextEngine v2 desktop editor (Lazarus/FPC LCL).

  All visual controls are declared in zcontext_editor.main.lfm. The form edits
  the active TV2Project model in memory, validates through
  Z.ContextEditor.Core, saves project.json and packs .ctxpkg packages. }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Variants, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ComCtrls, ExtCtrls,
  Z.ContextEngine.V2, Z.ContextEditor.Core;

type
  TEditorSelKind = (ekNone, ekProject, ekNode, ekTask, ekNumber, ekScriptUnit, ekResource);

  TTreeSel = class
  public
    Kind: TEditorSelKind;
    Node: TV2Node;
    Task: TV2Task;
    Number: TV2Number;
    UnitIndex: Integer;
    ResName: UTF8String;
  end;

  TMainForm = class(TForm)
    TopPanel: TPanel;
    LblBrand: TLabel;
    LblSub: TLabel;
    LblProject: TLabel;
    ToolPanel: TPanel;
    BtnOpen: TButton;
    BtnSave: TButton;
    BtnApply: TButton;
    BtnReload: TButton;
    BtnValidate: TButton;
    BtnPack: TButton;
    BtnRun: TButton;
    LblDirty: TLabel;
    WorkPanel: TPanel;
    TreePanel: TPanel;
    LblTreeTitle: TLabel;
    TreeProject: TTreeView;
    BtnAddNode: TButton;
    BtnAddTask: TButton;
    BtnAddNumber: TButton;
    BtnAddScript: TButton;
    BtnAddResource: TButton;
    BtnDeleteSel: TButton;
    PageEditor: TPageControl;
    TabProps: TTabSheet;
    LblSelKind: TLabel;
    LblName: TLabel;
    EdName: TEdit;
    LblSymbol: TLabel;
    EdSymbol: TEdit;
    LblID: TLabel;
    EdID: TEdit;
    LblClass: TLabel;
    EdClass: TEdit;
    LblJump: TLabel;
    EdJump: TEdit;
    LblEntry: TLabel;
    EdEntry: TEdit;
    LblLink: TLabel;
    EdLink: TEdit;
    LblOrigin: TLabel;
    EdOrigin: TEdit;
    LblCurrent: TLabel;
    EdCurrent: TEdit;
    LblCycle: TLabel;
    EdCycle: TEdit;
    LblUsedTime: TLabel;
    EdUsedTime: TEdit;
    ChkVisible: TCheckBox;
    ChkExpanded: TCheckBox;
    ChkVisibledTitle: TCheckBox;
    ChkPrintTrigger: TCheckBox;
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
    LblDetail: TLabel;
    MemoDetail: TMemo;
    TabScript: TTabSheet;
    ChkScriptActive: TCheckBox;
    LblScriptSymbol: TLabel;
    EdScriptSymbol: TEdit;
    LblScriptNote: TLabel;
    MemoScriptCode: TMemo;
    TabCheck: TTabSheet;
    LblCheckSummary: TLabel;
    MemoLog: TMemo;
    StatusBar: TStatusBar;
    SelectProjectDialog: TSelectDirectoryDialog;
    SavePackDialog: TSaveDialog;
    OpenResDialog: TOpenDialog;
    TimerSmoke: TTimer;

    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure TreeSelectionChanged(Sender: TObject; Node: TTreeNode);
    procedure EditChanged(Sender: TObject);
    procedure CheckChanged(Sender: TObject);
    procedure BtnOpenClick(Sender: TObject);
    procedure BtnSaveClick(Sender: TObject);
    procedure BtnApplyClick(Sender: TObject);
    procedure BtnReloadClick(Sender: TObject);
    procedure BtnValidateClick(Sender: TObject);
    procedure BtnPackClick(Sender: TObject);
    procedure BtnRunClick(Sender: TObject);
    procedure BtnAddNodeClick(Sender: TObject);
    procedure BtnAddTaskClick(Sender: TObject);
    procedure BtnAddNumberClick(Sender: TObject);
    procedure BtnAddScriptClick(Sender: TObject);
    procedure BtnAddResourceClick(Sender: TObject);
    procedure BtnDeleteSelClick(Sender: TObject);
    procedure TimerSmokeTimer(Sender: TObject);
  private
    FProject: TV2Project;
    FProjectDir: UTF8String;
    FHasProject: Boolean;
    FDirty: Boolean;
    FApplying: Boolean;
    FSmokeMode: Boolean;
    FLoadedItem: TTreeNode;
    FTreeSels: TList;
    FSelKind: TEditorSelKind;
    FSelNode: TV2Node;
    FSelTask: TV2Task;
    FSelNumber: TV2Number;
    FSelScriptTarget: TV2Script;
    FSelScriptUnit: TV2ScriptUnit;
    FSelScriptUnitIndex: Integer;
    FSelResName: UTF8String;

    procedure SetStatus(const s: string);
    procedure UpdateDirtyUI;
    procedure MarkDirty;
    procedure ClearTreeSels;
    procedure ClearFieldControls;
    procedure PopulateControls;
    procedure LoadSelectedItem(Item: TTreeNode);
    procedure RebuildTree;
    procedure AddNodeTree(ParentItem: TTreeNode; N: TV2Node; Depth: Integer; var Count: Integer);
    procedure AddTaskTree(ParentItem: TTreeNode; T: TV2Task; Depth: Integer; var Count: Integer);
    function AddTreeItem(ParentItem: TTreeNode; AKind: TEditorSelKind;
      ANode: TV2Node; ATask: TV2Task; ANum: TV2Number; AUnitIdx: Integer;
      const AResName: UTF8String; const Caption: UTF8String): TTreeNode;
    function TreeNodeOfSel(S: TTreeSel): TTreeNode;
    procedure SelectProjectItem;
    procedure SelectNodeItem(N: TV2Node);
    procedure SelectTaskItem(T: TV2Task);
    procedure SelectNumberItem(Num: TV2Number);
    procedure SelectScriptUnitItem(Idx: Integer);
    procedure SelectResourceItem(const ResName: UTF8String);
    procedure ReselectSelection(AKind: TEditorSelKind; ANode: TV2Node;
      ATask: TV2Task; ANum: TV2Number; AUnitIdx: Integer; const ARes: UTF8String);
    procedure SelectDefaultItem;
    function ApplyCurrentEdits: Boolean;
    function SaveProject: Boolean;
    function LoadProjectDir(const Dir: string; Quiet: Boolean): Boolean;
    function ConfirmDiscard: Boolean;
    function ConfirmAction(const Msg: string): Boolean;
    function RunValidationToLog: Boolean;
    procedure RunSmoke;
  public
    SmokeDir: string;
    SmokeResultFile: string;
    SmokeSaveTest: Boolean;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

uses
  Process;

function LclCat(const a, b: string): string;
begin
  SetLength(Result, Length(a) + Length(b));
  if Length(a) > 0 then
    Move(a[1], Result[1], Length(a));
  if Length(b) > 0 then
    Move(b[1], Result[Length(a) + 1], Length(b));
end;

function PathOfNodeIn(P: TV2Project; Target: TV2Node): UTF8String;
var
  found: UTF8String;

  procedure Walk(N: TV2Node; const ParentPath: UTF8String);
  var
    path: UTF8String;
    i: Integer;
  begin
    if found <> '' then
      Exit;
    path := NodePathOf(ParentPath, N.ID);
    if N = Target then
    begin
      found := path;
      Exit;
    end;
    for i := 0 to N.Children.Count - 1 do
      Walk(TV2Node(N.Children[i]), path);
  end;

begin
  found := '';
  if (P <> nil) and (P.Root <> nil) and (Target <> nil) then
    Walk(P.Root, '');
  Result := found;
end;

function PathOfTaskIn(P: TV2Project; Target: TV2Task): UTF8String;
var
  found: UTF8String;

  procedure Walk(T: TV2Task; const ParentPath: UTF8String);
  var
    path: UTF8String;
    i: Integer;
  begin
    if found <> '' then
      Exit;
    path := NodePathOf(ParentPath, T.ID);
    if T = Target then
    begin
      found := path;
      Exit;
    end;
    for i := 0 to T.Children.Count - 1 do
      Walk(TV2Task(T.Children[i]), path);
  end;

begin
  found := '';
  if (P <> nil) and (P.TaskRoot <> nil) and (Target <> nil) then
    Walk(P.TaskRoot, '');
  Result := found;
end;

function NodeTag(const Cls: UTF8String): UTF8String;
begin
  if SameText(string(Cls), 'Root') then Result := U8Text('（根）')
  else if SameText(string(Cls), 'Interactive') then Result := U8Text('（章）')
  else if SameText(string(Cls), 'InteractiveSub') then Result := U8Text('（选）')
  else if SameText(string(Cls), 'InteractivePopupBack') then Result := U8Text('（返）')
  else if SameText(string(Cls), 'Introduce') then Result := U8Text('（引）')
  else if SameText(string(Cls), 'Container') then Result := U8Text('（容）')
  else Result := U8Text('（?）');
end;

function VariantFromText(const s: string; const Old: Variant): Variant;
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

procedure TMainForm.FormCreate(Sender: TObject);
begin
  FTreeSels := TList.Create;
  FProject := nil;
  FProjectDir := '';
  FHasProject := False;
  FDirty := False;
  FApplying := False;
  FSmokeMode := False;
  FLoadedItem := nil;
  FSelKind := ekNone;
  UpdateDirtyUI;
  SetStatus('就绪');
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  ClearTreeSels;
  FTreeSels.Free;
  FProject.Free;
end;

procedure TMainForm.FormShow(Sender: TObject);
begin
  if SmokeDir <> '' then
  begin
    TimerSmoke.Enabled := True;
    Exit;
  end;
  if (ParamCount >= 1) and (Copy(ParamStr(1), 1, 2) <> '--') then
    LoadProjectDir(ParamStr(1), False);
end;

procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if FSmokeMode or not FHasProject or not FDirty then
    Exit;
  if MessageDlg('当前工程有未保存的修改，确定关闭？', mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    CanClose := False;
end;

procedure TMainForm.SetStatus(const s: string);
begin
  if Assigned(StatusBar) then
    StatusBar.SimpleText := s;
end;

procedure TMainForm.UpdateDirtyUI;
begin
  if not FHasProject then
  begin
    LblDirty.Caption := '状态：未加载工程';
    LblDirty.Font.Color := 8410241;
  end
  else if FDirty then
  begin
    LblDirty.Caption := '状态：已修改，未保存';
    LblDirty.Font.Color := clMaroon;
  end
  else
  begin
    LblDirty.Caption := '状态：已保存';
    LblDirty.Font.Color := 8410241;
  end;
end;

procedure TMainForm.MarkDirty;
begin
  if FApplying or not FHasProject then
    Exit;
  if not FDirty then
  begin
    FDirty := True;
    UpdateDirtyUI;
  end;
end;

procedure TMainForm.EditChanged(Sender: TObject);
begin
  MarkDirty;
end;

procedure TMainForm.CheckChanged(Sender: TObject);
begin
  MarkDirty;
end;

procedure TMainForm.ClearTreeSels;
var
  i: Integer;
begin
  for i := 0 to FTreeSels.Count - 1 do
    TObject(FTreeSels[i]).Free;
  FTreeSels.Clear;
end;

function TMainForm.AddTreeItem(ParentItem: TTreeNode; AKind: TEditorSelKind;
  ANode: TV2Node; ATask: TV2Task; ANum: TV2Number; AUnitIdx: Integer;
  const AResName: UTF8String; const Caption: UTF8String): TTreeNode;
var
  s: TTreeSel;
begin
  s := TTreeSel.Create;
  s.Kind := AKind;
  s.Node := ANode;
  s.Task := ATask;
  s.Number := ANum;
  s.UnitIndex := AUnitIdx;
  s.ResName := AResName;
  FTreeSels.Add(s);
  if ParentItem = nil then
    Result := TreeProject.Items.AddObject(nil, LclText(Caption), s)
  else
    Result := TreeProject.Items.AddChildObject(ParentItem, LclText(Caption), s);
end;

procedure TMainForm.AddNodeTree(ParentItem: TTreeNode; N: TV2Node; Depth: Integer; var Count: Integer);
var
  caption: UTF8String;
  tn: TTreeNode;
  i: Integer;
begin
  Inc(Count);
  if N.Text <> '' then
    caption := U8Text('[') + UTF8String(IntToStr(N.ID)) + U8Text('] ') + NodeTag(N.Cls) + U8Text(' ') + N.Text
  else
    caption := U8Text('[') + UTF8String(IntToStr(N.ID)) + U8Text('] ') + NodeTag(N.Cls) + U8Text(' ') + N.Cls;
  tn := AddTreeItem(ParentItem, ekNode, N, nil, nil, -1, '', caption);
  for i := 0 to N.Children.Count - 1 do
    AddNodeTree(tn, TV2Node(N.Children[i]), Depth + 1, Count);
  if Depth <= 1 then
    tn.Expanded := True;
end;

procedure TMainForm.AddTaskTree(ParentItem: TTreeNode; T: TV2Task; Depth: Integer; var Count: Integer);
var
  caption: UTF8String;
  tn: TTreeNode;
  i: Integer;
begin
  Inc(Count);
  if T.Name <> '' then
    caption := U8Text('[') + UTF8String(IntToStr(T.ID)) + U8Text('] ') + T.Name + U8Text(' · ') + T.Cls
  else
    caption := U8Text('[') + UTF8String(IntToStr(T.ID)) + U8Text('] ') + T.Cls;
  tn := AddTreeItem(ParentItem, ekTask, nil, T, nil, -1, '', caption);
  for i := 0 to T.Children.Count - 1 do
    AddTaskTree(tn, TV2Task(T.Children[i]), Depth + 1, Count);
  if Depth <= 1 then
    tn.Expanded := True;
end;

procedure TMainForm.RebuildTree;
var
  rootItem, secItem, tn: TTreeNode;
  count, i: Integer;
  p: TV2Project;
  n: TV2Number;
  u: TV2ScriptUnit;
  caption: UTF8String;
begin
  FApplying := True;
  try
    TreeProject.Items.BeginUpdate;
    try
      TreeProject.Items.Clear;
      ClearTreeSels;
      FLoadedItem := nil;
      p := FProject;
      if (p = nil) or not FHasProject then
        Exit;
      caption := U8Text('工程信息 · ') + p.Title;
      rootItem := AddTreeItem(nil, ekProject, nil, nil, nil, -1, '', caption);
      rootItem.Expanded := True;

      count := 0;
      if p.Root <> nil then
      begin
        secItem := TreeProject.Items.AddChild(rootItem, LclText(U8Text('剧情节点')));
        AddNodeTree(secItem, p.Root, 0, count);
        secItem.Text := LclText(U8Text('剧情节点 (') + UTF8String(IntToStr(count)) + U8Text(')'));
        secItem.Expanded := True;
      end;

      count := 0;
      if p.TaskRoot <> nil then
      begin
        secItem := TreeProject.Items.AddChild(rootItem, LclText(U8Text('任务')));
        for i := 0 to p.TaskRoot.Children.Count - 1 do
          AddTaskTree(secItem, TV2Task(p.TaskRoot.Children[i]), 0, count);
        secItem.Text := LclText(U8Text('任务 (') + UTF8String(IntToStr(count)) + U8Text(')'));
        secItem.Expanded := False;
      end;

      secItem := TreeProject.Items.AddChild(rootItem, LclText(U8Text('数值模块 (' + IntToStr(p.Numbers.Count) + ')')));
      for i := 0 to p.Numbers.Count - 1 do
      begin
        n := TV2Number(p.Numbers[i]);
        caption := n.SymbolName;
        if n.Name <> '' then
          caption := caption + U8Text(' · ') + n.Name;
        tn := AddTreeItem(secItem, ekNumber, nil, nil, n, -1, '', caption);
        tn.Expanded := False;
      end;
      secItem.Expanded := False;

      secItem := TreeProject.Items.AddChild(rootItem, LclText(U8Text('脚本库 (' + IntToStr(p.ScriptUnits.Count) + ')')));
      for i := 0 to p.ScriptUnits.Count - 1 do
      begin
        u := TV2ScriptUnit(p.ScriptUnits[i]);
        caption := u.Name;
        if caption = '' then
          caption := U8Text('(未命名)');
        AddTreeItem(secItem, ekScriptUnit, nil, nil, nil, i, '', caption);
      end;
      secItem.Expanded := False;

      secItem := TreeProject.Items.AddChild(rootItem, LclText(U8Text('资源文件 (' + IntToStr(p.ResourceNames.Count) + ')')));
      for i := 0 to p.ResourceNames.Count - 1 do
        AddTreeItem(secItem, ekResource, nil, nil, nil, -1, UTF8String(p.ResourceNames[i]), UTF8String(p.ResourceNames[i]));
      secItem.Expanded := False;
    finally
      TreeProject.Items.EndUpdate;
    end;
  finally
    FApplying := False;
  end;
end;

function TMainForm.TreeNodeOfSel(S: TTreeSel): TTreeNode;
var
  i: Integer;
begin
  Result := nil;
  if S = nil then
    Exit;
  for i := 0 to TreeProject.Items.Count - 1 do
    if TreeProject.Items[i].Data = S then
      Exit(TreeProject.Items[i]);
end;

procedure TMainForm.SelectProjectItem;
var
  i: Integer;
  s: TTreeSel;
  tn: TTreeNode;
begin
  for i := 0 to FTreeSels.Count - 1 do
  begin
    s := TTreeSel(FTreeSels[i]);
    if s.Kind = ekProject then
    begin
      tn := TreeNodeOfSel(s);
      if tn <> nil then
      begin
        TreeProject.Selected := tn;
        tn.MakeVisible;
      end;
      Exit;
    end;
  end;
end;

procedure TMainForm.SelectNodeItem(N: TV2Node);
var
  i: Integer;
  s: TTreeSel;
  tn: TTreeNode;
begin
  if N = nil then
    Exit;
  for i := 0 to FTreeSels.Count - 1 do
  begin
    s := TTreeSel(FTreeSels[i]);
    if (s.Kind = ekNode) and (s.Node = N) then
    begin
      tn := TreeNodeOfSel(s);
      if tn <> nil then
      begin
        TreeProject.Selected := tn;
        tn.MakeVisible;
      end;
      Exit;
    end;
  end;
end;

procedure TMainForm.SelectTaskItem(T: TV2Task);
var
  i: Integer;
  s: TTreeSel;
  tn: TTreeNode;
begin
  if T = nil then
    Exit;
  for i := 0 to FTreeSels.Count - 1 do
  begin
    s := TTreeSel(FTreeSels[i]);
    if (s.Kind = ekTask) and (s.Task = T) then
    begin
      tn := TreeNodeOfSel(s);
      if tn <> nil then
      begin
        TreeProject.Selected := tn;
        tn.MakeVisible;
      end;
      Exit;
    end;
  end;
end;

procedure TMainForm.SelectNumberItem(Num: TV2Number);
var
  i: Integer;
  s: TTreeSel;
  tn: TTreeNode;
begin
  if Num = nil then
    Exit;
  for i := 0 to FTreeSels.Count - 1 do
  begin
    s := TTreeSel(FTreeSels[i]);
    if (s.Kind = ekNumber) and (s.Number = Num) then
    begin
      tn := TreeNodeOfSel(s);
      if tn <> nil then
      begin
        TreeProject.Selected := tn;
        tn.MakeVisible;
      end;
      Exit;
    end;
  end;
end;

procedure TMainForm.SelectScriptUnitItem(Idx: Integer);
var
  i: Integer;
  s: TTreeSel;
  tn: TTreeNode;
begin
  for i := 0 to FTreeSels.Count - 1 do
  begin
    s := TTreeSel(FTreeSels[i]);
    if (s.Kind = ekScriptUnit) and (s.UnitIndex = Idx) then
    begin
      tn := TreeNodeOfSel(s);
      if tn <> nil then
      begin
        TreeProject.Selected := tn;
        tn.MakeVisible;
      end;
      Exit;
    end;
  end;
end;

procedure TMainForm.SelectResourceItem(const ResName: UTF8String);
var
  i: Integer;
  s: TTreeSel;
  tn: TTreeNode;
begin
  for i := 0 to FTreeSels.Count - 1 do
  begin
    s := TTreeSel(FTreeSels[i]);
    if (s.Kind = ekResource) and SameText(string(s.ResName), string(ResName)) then
    begin
      tn := TreeNodeOfSel(s);
      if tn <> nil then
      begin
        TreeProject.Selected := tn;
        tn.MakeVisible;
      end;
      Exit;
    end;
  end;
end;

procedure TMainForm.ReselectSelection(AKind: TEditorSelKind; ANode: TV2Node;
  ATask: TV2Task; ANum: TV2Number; AUnitIdx: Integer; const ARes: UTF8String);
begin
  case AKind of
    ekProject: SelectProjectItem;
    ekNode: if ANode <> nil then SelectNodeItem(ANode) else SelectProjectItem;
    ekTask: if ATask <> nil then SelectTaskItem(ATask) else SelectProjectItem;
    ekNumber: if ANum <> nil then SelectNumberItem(ANum) else SelectProjectItem;
    ekScriptUnit: SelectScriptUnitItem(AUnitIdx);
    ekResource: SelectResourceItem(ARes);
  else
    SelectProjectItem;
  end;
end;

procedure TMainForm.SelectDefaultItem;
var
  found: TV2Node;

  procedure Walk(N: TV2Node);
  var
    i: Integer;
  begin
    if (found <> nil) or (N = nil) then
      Exit;
    if SameText(string(N.Cls), 'Interactive') then
    begin
      found := N;
      Exit;
    end;
    for i := 0 to N.Children.Count - 1 do
      Walk(TV2Node(N.Children[i]));
  end;

begin
  found := nil;
  if (FProject <> nil) and (FProject.Root <> nil) then
    Walk(FProject.Root);
  if found <> nil then
    SelectNodeItem(found)
  else
    SelectProjectItem;
end;

procedure TMainForm.ClearFieldControls;
begin
  LblName.Visible := False;
  EdName.Visible := False;
  EdName.ReadOnly := False;
  LblSymbol.Visible := False;
  EdSymbol.Visible := False;
  EdSymbol.ReadOnly := False;
  LblID.Visible := False;
  EdID.Visible := False;
  EdID.ReadOnly := False;
  LblClass.Visible := False;
  EdClass.Visible := False;
  LblJump.Visible := False;
  EdJump.Visible := False;
  EdJump.ReadOnly := False;
  LblEntry.Visible := False;
  EdEntry.Visible := False;
  EdEntry.ReadOnly := False;
  LblLink.Visible := False;
  EdLink.Visible := False;
  EdLink.ReadOnly := False;
  LblOrigin.Visible := False;
  EdOrigin.Visible := False;
  LblCurrent.Visible := False;
  EdCurrent.Visible := False;
  LblCycle.Visible := False;
  EdCycle.Visible := False;
  LblUsedTime.Visible := False;
  EdUsedTime.Visible := False;

  ChkVisible.Visible := False;
  ChkExpanded.Visible := False;
  ChkVisibledTitle.Visible := False;
  ChkPrintTrigger.Visible := False;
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
  LblDetail.Visible := False;
  MemoDetail.Visible := False;
end;

procedure TMainForm.PopulateControls;
var
  path: UTF8String;
  cls: UTF8String;
begin
  ClearFieldControls;
  if not FHasProject or (FProject = nil) then
  begin
    LblSelKind.Caption := '未选择对象';
    ChkScriptActive.Visible := False;
    LblScriptSymbol.Visible := False;
    EdScriptSymbol.Visible := False;
    MemoScriptCode.ReadOnly := True;
    MemoScriptCode.Lines.Clear;
    Exit;
  end;

  case FSelKind of
    ekProject:
      begin
        LblSelKind.Caption := LclText(U8Text('工程信息 · ') + FProject.Title);
        LblName.Visible := True;
        EdName.Visible := True;
        LblName.Caption := '标题 Title';
        EdName.Text := LclText(FProject.Title);
        LblSymbol.Visible := True;
        EdSymbol.Visible := True;
        LblSymbol.Caption := '存档前缀 StateFilePrefix';
        EdSymbol.Text := LclText(FProject.StateFilePrefix);
        LblJump.Visible := True;
        EdJump.Visible := True;
        LblJump.Caption := '作者 Author';
        EdJump.Text := LclText(FProject.Author);
        LblEntry.Visible := True;
        EdEntry.Visible := True;
        LblEntry.Caption := '网站 Web';
        EdEntry.Text := LclText(FProject.Web);
        LblMain.Visible := True;
        MemoMain.Visible := True;
        LblMain.Caption := '欢迎语 Welcome（每行一条）';
        MemoMain.Lines.Assign(FProject.Welcome);
        LblDetail.Visible := True;
        MemoDetail.Visible := True;
        LblDetail.Caption := '授权文本 LicenseText（每行一条）';
        MemoDetail.Lines.Assign(FProject.LicenseText);
        ChkVisible.Visible := True;
        ChkVisible.Caption := '授权已激活';
        ChkVisible.Checked := FProject.LicenseActivated;
        ChkExpanded.Caption := '展开';
      end;

    ekNode:
      begin
        cls := FSelNode.Cls;
        path := PathOfNodeIn(FProject, FSelNode);
        LblSelKind.Caption := LclText(U8Text('剧情节点 · ') + path + U8Text(' · ') + cls);
        LblName.Visible := True;
        EdName.Visible := True;
        if SameText(string(cls), 'Interactive') then
          LblName.Caption := '章节标题 Text'
        else
          LblName.Caption := '文本 Text';
        EdName.Text := LclText(FSelNode.Text);
        LblID.Visible := True;
        EdID.Visible := True;
        LblID.Caption := 'ID';
        EdID.Text := IntToStr(FSelNode.ID);
        LblClass.Visible := True;
        EdClass.Visible := True;
        LblClass.Caption := '类 Class';
        EdClass.Text := LclText(cls);

        ChkExpanded.Caption := '展开';
        ChkExpanded.Visible := True;
        ChkExpanded.Checked := FSelNode.Expanded;

        if SameText(string(cls), 'Root') then
        begin
          LblSymbol.Visible := True;
          EdSymbol.Visible := True;
          LblSymbol.Caption := '入口路径 Entry';
          EdSymbol.Text := LclText(FSelNode.Entry);
        end
        else if SameText(string(cls), 'Interactive') then
        begin
          LblLink.Visible := True;
          EdLink.Visible := True;
          LblLink.Caption := '可见文本索引';
          EdLink.Text := IntToStr(FSelNode.ActiveOriginTextIndex);
          LblMain.Visible := True;
          MemoMain.Visible := True;
          LblMain.Caption := '正文 OriginText（每行一条）';
          MemoMain.Lines.Assign(FSelNode.OriginText);
          ChkVisibledTitle.Visible := True;
          ChkVisibledTitle.Caption := '标题可见';
          ChkVisibledTitle.Checked := FSelNode.VisibledTitle;
          ChkPrintTrigger.Visible := True;
          ChkPrintTrigger.Caption := '触发信息';
          ChkPrintTrigger.Checked := FSelNode.PrintTriggerInfo;
        end
        else if SameText(string(cls), 'InteractiveSub') then
        begin
          LblSymbol.Visible := True;
          EdSymbol.Visible := True;
          LblSymbol.Caption := '跳转路径 Jump';
          EdSymbol.Text := LclText(FSelNode.Jump);
          LblJump.Visible := True;
          EdJump.Visible := True;
          LblJump.Caption := '详情 Detail';
          EdJump.Text := LclText(FSelNode.Detail);
          LblLink.Visible := True;
          EdLink.Visible := True;
          LblLink.Caption := '关联任务进度 ID';
          EdLink.Text := IntToStr(FSelNode.LinkTaskProgress);
          LblEntry.Visible := True;
          EdEntry.Visible := True;
          LblEntry.Caption := '计划跳转索引';
          EdEntry.Text := IntToStr(FSelNode.ActivePlanIndex);
          ChkVisible.Visible := True;
          ChkVisible.Caption := '可见';
          ChkVisible.Checked := FSelNode.Visible;
          ChkUsesPopupJump.Visible := True;
          ChkUsesPopupJump.Caption := '弹窗跳转';
          ChkUsesPopupJump.Checked := FSelNode.UsesPopupJump;
          ChkUsedPlanJump.Visible := True;
          ChkUsedPlanJump.Caption := '计划跳转';
          ChkUsedPlanJump.Checked := FSelNode.UsedPlanJump;
          ChkNoVisibleEffect.Visible := True;
          ChkNoVisibleEffect.Caption := '无可见时生效';
          ChkNoVisibleEffect.Checked := FSelNode.NoVisibleTimeCanShowEffect;
        end
        else if SameText(string(cls), 'InteractivePopupBack') then
        begin
          ChkVisible.Visible := True;
          ChkVisible.Caption := '可见';
          ChkVisible.Checked := FSelNode.Visible;
        end
        else if SameText(string(cls), 'Introduce') then
        begin
          LblSymbol.Visible := True;
          EdSymbol.Visible := True;
          LblSymbol.Caption := '引导目标 introduceNode';
          EdSymbol.Text := LclText(FSelNode.IntroduceNode);
        end;
      end;

    ekTask:
      begin
        path := PathOfTaskIn(FProject, FSelTask);
        LblSelKind.Caption := LclText(U8Text('任务 · ') + path + U8Text(' · ') + FSelTask.Cls);
        LblName.Visible := True;
        EdName.Visible := True;
        LblName.Caption := '任务名称 Name';
        EdName.Text := LclText(FSelTask.Name);
        LblSymbol.Visible := True;
        EdSymbol.Visible := True;
        LblSymbol.Caption := '标记 Flag';
        EdSymbol.Text := LclText(FSelTask.Flag);
        LblID.Visible := True;
        EdID.Visible := True;
        LblID.Caption := 'ID';
        EdID.Text := IntToStr(FSelTask.ID);
        LblClass.Visible := True;
        EdClass.Visible := True;
        LblClass.Caption := '类 Class';
        EdClass.Text := LclText(FSelTask.Cls);
        LblJump.Visible := True;
        EdJump.Visible := True;
        LblJump.Caption := '状态信息 StateInformation';
        EdJump.Text := LclText(FSelTask.StateInformation);
        LblCycle.Visible := True;
        EdCycle.Visible := True;
        LblCycle.Caption := '计时周期 TriggerCycle';
        EdCycle.Text := FloatToStr(FSelTask.TriggerCycle);
        LblUsedTime.Visible := True;
        EdUsedTime.Visible := True;
        LblUsedTime.Caption := '已用时间 UsedTime';
        EdUsedTime.Text := FloatToStr(FSelTask.UsedTime);
        ChkVisible.Visible := True;
        ChkVisible.Caption := '可见';
        ChkVisible.Checked := FSelTask.Visible;
        ChkTaskExtracted.Visible := True;
        ChkTaskExtracted.Caption := '已提取';
        ChkTaskExtracted.Checked := FSelTask.Extracted;
        ChkTaskSilence.Visible := True;
        ChkTaskSilence.Caption := '静默';
        ChkTaskSilence.Checked := FSelTask.Silence;
        ChkTaskOpened.Visible := True;
        ChkTaskOpened.Caption := '已打开';
        ChkTaskOpened.Checked := FSelTask.StateOpened;
        ChkTaskFinished.Visible := True;
        ChkTaskFinished.Caption := '已完成';
        ChkTaskFinished.Checked := FSelTask.StateFinished;
        ChkTaskTimer.Visible := True;
        ChkTaskTimer.Caption := '启用计时';
        ChkTaskTimer.Checked := FSelTask.EnabledTimer;
        LblMain.Visible := True;
        MemoMain.Visible := True;
        LblMain.Caption := '任务文本 Text（可多行）';
        MemoMain.Text := LclText(FSelTask.Text);
        LblDetail.Visible := True;
        MemoDetail.Visible := True;
        LblDetail.Caption := '描述 Description（每行一条）';
        MemoDetail.Lines.Assign(FSelTask.Description);
      end;

    ekNumber:
      begin
        LblSelKind.Caption := LclText(U8Text('数值模块 · ') + FSelNumber.SymbolName);
        LblName.Visible := True;
        EdName.Visible := True;
        LblName.Caption := '显示名称 Name';
        EdName.Text := LclText(FSelNumber.Name);
        LblSymbol.Visible := True;
        EdSymbol.Visible := True;
        LblSymbol.Caption := '符号名 SymbolName';
        EdSymbol.Text := LclText(FSelNumber.SymbolName);
        LblOrigin.Visible := True;
        EdOrigin.Visible := True;
        LblOrigin.Caption := '初值 Origin';
        EdOrigin.Text := VarToStr(FSelNumber.Origin);
        LblCurrent.Visible := True;
        EdCurrent.Visible := True;
        LblCurrent.Caption := '当前值 Current';
        EdCurrent.Text := VarToStr(FSelNumber.Current);
        LblMain.Visible := True;
        MemoMain.Visible := True;
        LblMain.Caption := '说明 Description';
        MemoMain.Text := LclText(FSelNumber.Description);
        LblDetail.Visible := True;
        MemoDetail.Visible := True;
        LblDetail.Caption := '详细说明 DetailDescription';
        MemoDetail.Text := LclText(FSelNumber.DetailDescription);
      end;

    ekScriptUnit:
      begin
        LblSelKind.Caption := LclText(U8Text('脚本库单元 · ') + FSelScriptUnit.Name);
        LblName.Visible := True;
        EdName.Visible := True;
        LblName.Caption := '单元名称 Name';
        EdName.Text := LclText(FSelScriptUnit.Name);
      end;

    ekResource:
      begin
        LblSelKind.Caption := LclText(U8Text('资源文件（只读）· ') + FSelResName);
        LblName.Visible := True;
        EdName.Visible := True;
        EdName.ReadOnly := True;
        LblName.Caption := '文件名 Name';
        EdName.Text := LclText(FSelResName);
      end;
  else
    begin
      LblSelKind.Caption := '未选择对象';
    end;
  end;

  { Script tab state }
  if FSelKind in [ekNode, ekTask, ekNumber] then
  begin
    if FSelScriptTarget <> nil then
    begin
      ChkScriptActive.Visible := True;
      LblScriptSymbol.Visible := True;
      EdScriptSymbol.Visible := True;
      ChkScriptActive.Checked := FSelScriptTarget.Active;
      EdScriptSymbol.Text := LclText(FSelScriptTarget.SymbolName);
      MemoScriptCode.ReadOnly := False;
      MemoScriptCode.Lines.Assign(FSelScriptTarget.Code);
      LblScriptNote.Caption := '节点、任务与数值脚本保留旧脚本原文，由 Z.PascalScript 重写器在运行时编译；脚本库单元直接使用 PascalScript 源。';
    end;
  end
  else if FSelKind = ekScriptUnit then
  begin
    ChkScriptActive.Visible := False;
    LblScriptSymbol.Visible := False;
    EdScriptSymbol.Visible := False;
    MemoScriptCode.ReadOnly := False;
    MemoScriptCode.Lines.Assign(FSelScriptUnit.Source);
    LblScriptNote.Caption := '脚本库单元源码（Z.PascalScript）：在下方直接编辑单元实现。';
  end
  else
  begin
    ChkScriptActive.Visible := False;
    LblScriptSymbol.Visible := False;
    EdScriptSymbol.Visible := False;
    MemoScriptCode.ReadOnly := True;
    MemoScriptCode.Lines.Clear;
    LblScriptNote.Caption := '当前对象没有可编辑脚本。';
  end;
end;

procedure TMainForm.LoadSelectedItem(Item: TTreeNode);
var
  sel: TTreeSel;
begin
  FApplying := True;
  try
    FSelKind := ekNone;
    FSelNode := nil;
    FSelTask := nil;
    FSelNumber := nil;
    FSelScriptTarget := nil;
    FSelScriptUnit := nil;
    FSelScriptUnitIndex := -1;
    FSelResName := '';
    FLoadedItem := Item;
    if (Item = nil) or (Item.Data = nil) or not FHasProject or (FProject = nil) then
    begin
      PopulateControls;
      Exit;
    end;
    sel := TTreeSel(Item.Data);
    FSelKind := sel.Kind;
    case sel.Kind of
      ekProject: ;
      ekNode:
        begin
          FSelNode := sel.Node;
          FSelScriptTarget := FSelNode.Script;
        end;
      ekTask:
        begin
          FSelTask := sel.Task;
          FSelScriptTarget := FSelTask.Script;
        end;
      ekNumber:
        begin
          FSelNumber := sel.Number;
          FSelScriptTarget := FSelNumber.Script;
        end;
      ekScriptUnit:
        begin
          FSelScriptUnitIndex := sel.UnitIndex;
          if (sel.UnitIndex >= 0) and (sel.UnitIndex < FProject.ScriptUnits.Count) then
            FSelScriptUnit := TV2ScriptUnit(FProject.ScriptUnits[sel.UnitIndex]);
        end;
      ekResource:
        FSelResName := sel.ResName;
    end;
    PopulateControls;
  finally
    FApplying := False;
  end;
end;

procedure TMainForm.TreeSelectionChanged(Sender: TObject; Node: TTreeNode);
begin
  if FApplying or not FHasProject then
    Exit;
  if FDirty and (FSelKind <> ekNone) and (FLoadedItem <> nil) then
  begin
    if not ApplyCurrentEdits then
    begin
      FApplying := True;
      try
        TreeProject.Selected := FLoadedItem;
      finally
        FApplying := False;
      end;
      Exit;
    end;
  end;
  LoadSelectedItem(TreeProject.Selected);
end;

function TMainForm.ApplyCurrentEdits: Boolean;
var
  i: Integer;
  d: Double;
begin
  Result := False;
  if not FHasProject or (FProject = nil) or (FSelKind = ekNone) then
    Exit(True);
  try
    case FSelKind of
      ekProject:
        begin
          FProject.Title := U8Text(EdName.Text);
          FProject.StateFilePrefix := U8Text(EdSymbol.Text);
          FProject.Author := U8Text(EdJump.Text);
          FProject.Web := U8Text(EdEntry.Text);
          FProject.Welcome.Assign(MemoMain.Lines);
          FProject.LicenseText.Assign(MemoDetail.Lines);
          FProject.LicenseActivated := ChkVisible.Checked;
        end;

      ekNode:
        begin
          if FSelNode = nil then
            Exit(True);
          i := StrToIntDef(Trim(EdID.Text), FSelNode.ID);
          FSelNode.ID := i;
          FSelNode.Text := U8Text(EdName.Text);
          FSelNode.Expanded := ChkExpanded.Checked;
          if SameText(string(FSelNode.Cls), 'Root') then
            FSelNode.Entry := U8Text(EdSymbol.Text)
          else if SameText(string(FSelNode.Cls), 'Interactive') then
          begin
            FSelNode.ActiveOriginTextIndex := StrToIntDef(Trim(EdLink.Text), -1);
            FSelNode.OriginText.Assign(MemoMain.Lines);
            FSelNode.VisibledTitle := ChkVisibledTitle.Checked;
            FSelNode.PrintTriggerInfo := ChkPrintTrigger.Checked;
          end
          else if SameText(string(FSelNode.Cls), 'InteractiveSub') then
          begin
            FSelNode.Jump := U8Text(EdSymbol.Text);
            FSelNode.Detail := U8Text(EdJump.Text);
            FSelNode.LinkTaskProgress := StrToIntDef(Trim(EdLink.Text), -1);
            FSelNode.ActivePlanIndex := StrToIntDef(Trim(EdEntry.Text), -1);
            FSelNode.Visible := ChkVisible.Checked;
            FSelNode.UsesPopupJump := ChkUsesPopupJump.Checked;
            FSelNode.UsedPlanJump := ChkUsedPlanJump.Checked;
            FSelNode.NoVisibleTimeCanShowEffect := ChkNoVisibleEffect.Checked;
          end
          else if SameText(string(FSelNode.Cls), 'InteractivePopupBack') then
            FSelNode.Visible := ChkVisible.Checked
          else if SameText(string(FSelNode.Cls), 'Introduce') then
            FSelNode.IntroduceNode := U8Text(EdSymbol.Text);
        end;

      ekTask:
        begin
          if FSelTask = nil then
            Exit(True);
          FSelTask.ID := StrToIntDef(Trim(EdID.Text), FSelTask.ID);
          FSelTask.Name := U8Text(EdName.Text);
          FSelTask.Flag := U8Text(EdSymbol.Text);
          FSelTask.StateInformation := U8Text(EdJump.Text);
          if TryStrToFloat(Trim(EdCycle.Text), d) then
            FSelTask.TriggerCycle := d;
          if TryStrToFloat(Trim(EdUsedTime.Text), d) then
            FSelTask.UsedTime := d;
          FSelTask.Visible := ChkVisible.Checked;
          FSelTask.Extracted := ChkTaskExtracted.Checked;
          FSelTask.Silence := ChkTaskSilence.Checked;
          FSelTask.StateOpened := ChkTaskOpened.Checked;
          FSelTask.StateFinished := ChkTaskFinished.Checked;
          FSelTask.EnabledTimer := ChkTaskTimer.Checked;
          FSelTask.Text := U8Text(MemoMain.Text);
          FSelTask.Description.Assign(MemoDetail.Lines);
        end;

      ekNumber:
        begin
          if FSelNumber = nil then
            Exit(True);
          FSelNumber.Name := U8Text(EdName.Text);
          FSelNumber.SymbolName := U8Text(EdSymbol.Text);
          FSelNumber.Origin := VariantFromText(EdOrigin.Text, FSelNumber.Origin);
          FSelNumber.Current := VariantFromText(EdCurrent.Text, FSelNumber.Current);
          FSelNumber.Description := U8Text(MemoMain.Text);
          FSelNumber.DetailDescription := U8Text(MemoDetail.Text);
        end;

      ekScriptUnit:
        begin
          if FSelScriptUnit = nil then
            Exit(True);
          FSelScriptUnit.Name := U8Text(EdName.Text);
          FSelScriptUnit.Source.Assign(MemoScriptCode.Lines);
        end;

      ekResource: ;
    end;

    if FSelKind in [ekNode, ekTask, ekNumber] then
    begin
      if FSelScriptTarget <> nil then
      begin
        FSelScriptTarget.Active := ChkScriptActive.Checked;
        FSelScriptTarget.SymbolName := U8Text(EdScriptSymbol.Text);
        FSelScriptTarget.UsedSymbolName := Trim(EdScriptSymbol.Text) <> '';
        FSelScriptTarget.Code.Assign(MemoScriptCode.Lines);
      end;
    end;
    Result := True;
  except
    on E: Exception do
    begin
      ShowMessage('应用修改失败：' + E.Message);
      Result := False;
    end;
  end;
end;

function TMainForm.SaveProject: Boolean;
var
  saveKind: TEditorSelKind;
  saveNode: TV2Node;
  saveTask: TV2Task;
  saveNum: TV2Number;
  saveUnit: Integer;
  saveRes: UTF8String;
begin
  Result := False;
  if not FHasProject or (FProject = nil) then
    Exit;
  if not ApplyCurrentEdits then
    Exit;
  if not SaveProjectToDir(FProject, FProjectDir) then
  begin
    ShowMessage('保存 project.json 失败，请检查目录写入权限。');
    Exit;
  end;
  saveKind := FSelKind;
  saveNode := FSelNode;
  saveTask := FSelTask;
  saveNum := FSelNumber;
  saveUnit := FSelScriptUnitIndex;
  saveRes := FSelResName;
  FDirty := False;
  RebuildTree;
  ReselectSelection(saveKind, saveNode, saveTask, saveNum, saveUnit, saveRes);
  UpdateDirtyUI;
  SetStatus('已保存 project.json');
  Result := True;
end;

function TMainForm.ConfirmDiscard: Boolean;
begin
  if (not FDirty) or FSmokeMode then
    Exit(True);
  Result := MessageDlg('当前工程有未保存的修改，确定放弃？', mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

function TMainForm.ConfirmAction(const Msg: string): Boolean;
begin
  if FSmokeMode then
    Exit(True);
  Result := MessageDlg(Msg, mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

function TMainForm.LoadProjectDir(const Dir: string; Quiet: Boolean): Boolean;
var
  d: string;
begin
  Result := False;
  if not Quiet and not ConfirmDiscard then
    Exit;
  d := IncludeTrailingPathDelimiter(Dir);
  try
    if FProject <> nil then
    begin
      ClearTreeSels;
      TreeProject.Items.Clear;
      FProject.Free;
      FProject := nil;
    end;
    FHasProject := False;
    FDirty := False;
    FLoadedItem := nil;
    FSelKind := ekNone;
    FSelNode := nil;
    FSelTask := nil;
    FSelNumber := nil;
    FSelScriptTarget := nil;
    FSelScriptUnit := nil;
    FSelScriptUnitIndex := -1;
    FSelResName := '';
    FProject := TV2Project.Create;
    try
      FProject.LoadJsonFile(U8Text(d) + U8Text('project.json'));
    except
      on E: Exception do
      begin
        FProject.Free;
        FProject := nil;
        FHasProject := False;
        UpdateDirtyUI;
        if not Quiet then
          ShowMessage('打开工程失败：' + E.Message);
        Exit;
      end;
    end;
    FProjectDir := U8Text(d);
    FHasProject := True;
    FDirty := False;
    LblProject.Caption := ExtractFileName(ExcludeTrailingPathDelimiter(Dir));
    RebuildTree;
    SelectDefaultItem;
    UpdateDirtyUI;
    SetStatus('已加载 v2 工程：' + LclText(FProject.Title));
    Result := True;
  except
    on E: Exception do
    begin
      if not Quiet then
        ShowMessage('打开工程失败：' + E.Message);
      Result := False;
    end;
  end;
end;

procedure TMainForm.BtnOpenClick(Sender: TObject);
begin
  if SelectProjectDialog.Execute then
    LoadProjectDir(SelectProjectDialog.FileName, False);
end;

procedure TMainForm.BtnSaveClick(Sender: TObject);
begin
  SaveProject;
end;

procedure TMainForm.BtnApplyClick(Sender: TObject);
begin
  if not FHasProject then
    Exit;
  if ApplyCurrentEdits then
  begin
    FDirty := True;
    UpdateDirtyUI;
    SetStatus('修改已应用到内存模型（尚未保存）');
  end;
end;

procedure TMainForm.BtnReloadClick(Sender: TObject);
begin
  if not FHasProject then
    Exit;
  if not ConfirmDiscard then
    Exit;
  LoadProjectDir(string(FProjectDir), True);
end;

function TMainForm.RunValidationToLog: Boolean;
var
  v: TContextValidation;
begin
  Result := False;
  if not FHasProject or (FProject = nil) then
    Exit;
  v := ValidateProject(FProject, FProjectDir + U8Text('resources'));
  try
    MemoLog.Lines.Clear;
    v.SaveToLines(MemoLog.Lines);
    LblCheckSummary.Caption := LclText(v.Summary);
    Result := v.Ok;
    if Result then
      SetStatus('验证通过：' + LclText(v.Summary))
    else
      SetStatus('验证未通过：' + LclText(v.Summary));
  finally
    v.Free;
  end;
end;

procedure TMainForm.BtnValidateClick(Sender: TObject);
begin
  if not FHasProject then
    Exit;
  if not ApplyCurrentEdits then
    Exit;
  RunValidationToLog;
  PageEditor.ActivePage := TabCheck;
end;

procedure TMainForm.BtnPackClick(Sender: TObject);
var
  outFile: UTF8String;
begin
  if not FHasProject or (FProject = nil) then
    Exit;
  if not ApplyCurrentEdits then
    Exit;
  if not RunValidationToLog then
  begin
    PageEditor.ActivePage := TabCheck;
    ShowMessage('验证未通过，请先修复错误后再打包。');
    Exit;
  end;
  SavePackDialog.InitialDir := ExcludeTrailingPathDelimiter(string(FProjectDir));
  if FProject.StateFilePrefix <> '' then
    SavePackDialog.FileName := string(FProject.StateFilePrefix) + '.ctxpkg'
  else
    SavePackDialog.FileName := 'game.ctxpkg';
  if not SavePackDialog.Execute then
    Exit;
  outFile := U8Text(SavePackDialog.FileName);
  if PackProjectToFile(FProject, FProjectDir, outFile) then
    SetStatus('已打包：' + SavePackDialog.FileName)
  else
    ShowMessage('打包失败，请检查资源目录和输出路径。');
end;

procedure TMainForm.BtnRunClick(Sender: TObject);
var
  runner: string;
  proc: TProcess;
begin
  if not FHasProject then
    Exit;
  if not ApplyCurrentEdits then
    Exit;
  if FDirty then
    if not SaveProject then
      Exit;
  runner := ExtractFilePath(ParamStr(0)) + 'zcontext_runner.exe';
  if not FileExists(runner) then
  begin
    ShowMessage('未找到运行器：' + runner + #13#10 + '请先构建 zcontext_runner。');
    Exit;
  end;
  try
    proc := TProcess.Create(nil);
    try
      proc.Executable := runner;
      proc.Parameters.Add(ExcludeTrailingPathDelimiter(string(FProjectDir)));
      proc.Options := [poNoConsole];
      proc.Execute;
    finally
      proc.Free;
    end;
    SetStatus('已启动运行预览');
  except
    on E: Exception do
      ShowMessage('启动运行预览失败：' + E.Message);
  end;
end;

procedure TMainForm.BtnAddNodeClick(Sender: TObject);
var
  parent: TV2Node;
  newNode: TV2Node;
begin
  if not FHasProject or (FProject = nil) then
    Exit;
  if not ApplyCurrentEdits then
    Exit;
  if FSelKind = ekNode then
    parent := FSelNode
  else if FSelKind = ekProject then
    parent := FProject.Root
  else
  begin
    SetStatus('请先选中剧情节点或工程信息，再添加节点');
    Exit;
  end;
  if parent = nil then
    Exit;
  newNode := AddChildNode(parent);
  if newNode = nil then
    Exit;
  FDirty := True;
  UpdateDirtyUI;
  RebuildTree;
  SelectNodeItem(newNode);
  SetStatus('已添加节点：' + LclText(newNode.Cls) + ' · ' + LclText(newNode.Text));
end;

procedure TMainForm.BtnAddTaskClick(Sender: TObject);
var
  parent: TV2Task;
  newTask: TV2Task;
begin
  if not FHasProject or (FProject = nil) or (FProject.TaskRoot = nil) then
    Exit;
  if not ApplyCurrentEdits then
    Exit;
  if FSelKind = ekTask then
    parent := FSelTask
  else
    parent := FProject.TaskRoot;
  newTask := AddChildTask(parent);
  if newTask = nil then
    Exit;
  FDirty := True;
  UpdateDirtyUI;
  RebuildTree;
  SelectTaskItem(newTask);
  SetStatus('已添加任务：' + LclText(newTask.Name));
end;

procedure TMainForm.BtnAddNumberClick(Sender: TObject);
var
  num: TV2Number;
begin
  if not FHasProject or (FProject = nil) then
    Exit;
  if not ApplyCurrentEdits then
    Exit;
  num := AddNumber(FProject);
  if num = nil then
    Exit;
  FDirty := True;
  UpdateDirtyUI;
  RebuildTree;
  SelectNumberItem(num);
  SetStatus('已添加数值模块：' + LclText(num.SymbolName));
end;

procedure TMainForm.BtnAddScriptClick(Sender: TObject);
var
  idx: Integer;
begin
  if not FHasProject or (FProject = nil) then
    Exit;
  if not ApplyCurrentEdits then
    Exit;
  AddScriptUnit(FProject);
  idx := FProject.ScriptUnits.Count - 1;
  if idx < 0 then
    Exit;
  FDirty := True;
  UpdateDirtyUI;
  RebuildTree;
  SelectScriptUnitItem(idx);
  SetStatus('已添加脚本库单元');
end;

procedure TMainForm.BtnAddResourceClick(Sender: TObject);
var
  res: UTF8String;
begin
  if not FHasProject or (FProject = nil) then
    Exit;
  if not ApplyCurrentEdits then
    Exit;
  OpenResDialog.InitialDir := ExcludeTrailingPathDelimiter(string(FProjectDir));
  if not OpenResDialog.Execute then
    Exit;
  if not AddResourceFile(FProject, FProjectDir, U8Text(OpenResDialog.FileName), res) then
  begin
    ShowMessage('添加资源失败，请检查源文件和目录写入权限。');
    Exit;
  end;
  FDirty := True;
  UpdateDirtyUI;
  RebuildTree;
  SelectResourceItem(res);
  SetStatus('已添加资源：' + LclText(res));
end;

procedure TMainForm.BtnDeleteSelClick(Sender: TObject);
var
  targetNode: TV2Node;
  targetTask: TV2Task;
  targetNum: TV2Number;
  unitIdx: Integer;
  msg: string;
begin
  if not FHasProject or (FProject = nil) or (FSelKind = ekNone) then
    Exit;
  case FSelKind of
    ekNode:
      begin
        targetNode := FSelNode;
        if (targetNode = nil) or (targetNode = FProject.Root) then
        begin
          SetStatus('根节点不可删除');
          Exit;
        end;
        msg := '确定删除节点及其全部子节点吗？' + #13#10 + LclText(targetNode.Text);
        if not ConfirmAction(msg) then
          Exit;
        if RemoveNode(FProject, targetNode) then
        begin
          FDirty := True;
          FSelKind := ekNone;
          FSelNode := nil;
          RebuildTree;
          SelectProjectItem;
          UpdateDirtyUI;
          SetStatus('已删除节点');
        end;
      end;
    ekTask:
      begin
        targetTask := FSelTask;
        if (targetTask = nil) or (targetTask = FProject.TaskRoot) then
        begin
          SetStatus('任务根节点不可删除');
          Exit;
        end;
        msg := '确定删除任务及其全部子任务吗？' + #13#10 + LclText(targetTask.Name);
        if not ConfirmAction(msg) then
          Exit;
        if RemoveTask(FProject, targetTask) then
        begin
          FDirty := True;
          FSelKind := ekNone;
          FSelTask := nil;
          RebuildTree;
          SelectProjectItem;
          UpdateDirtyUI;
          SetStatus('已删除任务');
        end;
      end;
    ekNumber:
      begin
        targetNum := FSelNumber;
        if targetNum = nil then
          Exit;
        msg := '确定删除数值模块吗？' + #13#10 + LclText(targetNum.SymbolName);
        if not ConfirmAction(msg) then
          Exit;
        if RemoveNumber(FProject, targetNum) then
        begin
          FDirty := True;
          FSelKind := ekNone;
          FSelNumber := nil;
          RebuildTree;
          SelectProjectItem;
          UpdateDirtyUI;
          SetStatus('已删除数值模块');
        end;
      end;
    ekScriptUnit:
      begin
        unitIdx := FSelScriptUnitIndex;
        if not ConfirmAction('确定删除该脚本库单元吗？') then
          Exit;
        if RemoveScriptUnit(FProject, unitIdx) then
        begin
          FDirty := True;
          FSelKind := ekNone;
          FSelScriptUnit := nil;
          FSelScriptUnitIndex := -1;
          RebuildTree;
          SelectProjectItem;
          UpdateDirtyUI;
          SetStatus('已删除脚本库单元');
        end;
      end;
  else
    SetStatus('该对象不可删除');
  end;
end;

procedure TMainForm.RunSmoke;
var
  res: TStringList;
  msg: string;
  orig, origNum, origTitle, origOrigin, nodePath, origNumSym: string;
  codeOrig: TStringList;
  v: TContextValidation;
  p2: TV2Project;
  n2: TV2Node;
  num: TV2Number;
  keepNode: TV2Node;
begin
  FSmokeMode := True;
  res := TStringList.Create;
  msg := '';
  try
    try
      if not LoadProjectDir(SmokeDir, True) then
        raise Exception.Create('load failed');
      if TreeProject.Items.Count < 5 then
        raise Exception.Create('tree not populated');
      if FSelKind <> ekNode then
        raise Exception.Create('default selection is not a node');
      if FSelNode = nil then
        raise Exception.Create('selected node is nil');
      keepNode := FSelNode;
      orig := EdName.Text;
      EdName.Text := orig + ' *';
      if not ApplyCurrentEdits then
        raise Exception.Create('apply failed');
      if FSelNode.Text <> U8Text(orig + ' *') then
        raise Exception.Create('edited text not applied');
      EdName.Text := orig;
      if not ApplyCurrentEdits then
        raise Exception.Create('restore apply failed');
      if FSelNode.Text <> U8Text(orig) then
        raise Exception.Create('edited text not restored');

      { Script code editing roundtrip on the selected node. }
      if FSelScriptTarget <> nil then
      begin
        codeOrig := TStringList.Create;
        try
          codeOrig.Assign(FSelScriptTarget.Code);
          MemoScriptCode.Lines.Assign(codeOrig);
          MemoScriptCode.Lines.Add('// smoke');
          if not ApplyCurrentEdits then
            raise Exception.Create('script apply failed');
          if (FSelScriptTarget.Code.Count <> codeOrig.Count + 1) or
             (Trim(FSelScriptTarget.Code[FSelScriptTarget.Code.Count - 1]) <> '// smoke') then
            raise Exception.Create('script edit not applied');
          MemoScriptCode.Lines.Assign(codeOrig);
          if not ApplyCurrentEdits then
            raise Exception.Create('script restore apply failed');
          if FSelScriptTarget.Code.Count <> codeOrig.Count then
            raise Exception.Create('script edit not restored');
        finally
          codeOrig.Free;
        end;
      end;

      { Number property roundtrip. }
      if FProject.Numbers.Count > 0 then
      begin
        num := TV2Number(FProject.Numbers[0]);
        SelectNumberItem(num);
        if FSelKind <> ekNumber then
          raise Exception.Create('number selection failed');
        origNumSym := EdSymbol.Text;
        origNum := EdName.Text;
        if origNumSym = '' then
          raise Exception.Create('number symbol not populated');
        EdName.Text := LclCat(origNum, LclText(U8Text('测')));
        if not ApplyCurrentEdits then
          raise Exception.Create('number apply failed');
        if num.Name <> U8Text(LclCat(origNum, LclText(U8Text('测')))) then
          raise Exception.Create('number edit not applied');
        EdName.Text := origNum;
        if not ApplyCurrentEdits then
          raise Exception.Create('number restore failed');
      end;

      { Project selection loads metadata. }
      SelectProjectItem;
      if FSelKind <> ekProject then
        raise Exception.Create('project selection failed');
      origTitle := EdName.Text;
      if origTitle <> LclText(FProject.Title) then
        raise Exception.Create('project title not populated');

      { Task selection if the project has tasks. }
      if FProject.TaskRoot.Children.Count > 0 then
      begin
        SelectTaskItem(TV2Task(FProject.TaskRoot.Children[0]));
        if FSelKind <> ekTask then
          raise Exception.Create('task selection failed');
        if EdClass.Text <> LclText(TV2Task(FProject.TaskRoot.Children[0]).Cls) then
          raise Exception.Create('task class not populated');
      end;

      SelectNodeItem(keepNode);
      if FSelKind <> ekNode then
        raise Exception.Create('node reselection failed');

      { Optional GUI save + reload utf-8 roundtrip (run only on a temp copy). }
      if SmokeSaveTest then
      begin
        nodePath := string(PathOfNodeIn(FProject, FSelNode));
        orig := EdName.Text;
        origOrigin := MemoMain.Text;
        EdName.Text := LclCat(orig, LclText(U8Text('·测')));
        MemoMain.Text := LclCat(origOrigin, LclText(U8Text('，中文校验')));
        if not ApplyCurrentEdits then
          raise Exception.Create('save-test apply failed');
        if not SaveProject then
          raise Exception.Create('save-test save failed');
        p2 := TV2Project.Create;
        try
          p2.LoadJsonFile(FProjectDir + U8Text('project.json'));
          n2 := FindNodeByPath(p2, U8Text(nodePath));
          if n2 = nil then
            raise Exception.Create('save-test reload node missing');
          if n2.Text <> U8Text(LclCat(orig, LclText(U8Text('·测')))) then
            raise Exception.Create('save-test utf8 title mismatch');
          if Pos(U8Text('，中文校验'), string(n2.OriginText.Text)) = 0 then
            raise Exception.Create('save-test utf8 memo mismatch');
        finally
          p2.Free;
        end;
        EdName.Text := orig;
        MemoMain.Text := origOrigin;
        if not ApplyCurrentEdits then
          raise Exception.Create('save-test restore apply failed');
        if not SaveProject then
          raise Exception.Create('save-test restore save failed');
        p2 := TV2Project.Create;
        try
          p2.LoadJsonFile(FProjectDir + U8Text('project.json'));
          n2 := FindNodeByPath(p2, U8Text(nodePath));
          if (n2 = nil) or (n2.Text <> U8Text(orig)) then
            raise Exception.Create('save-test restore mismatch');
        finally
          p2.Free;
        end;
      end;

      v := ValidateProject(FProject, FProjectDir + U8Text('resources'));
      try
        MemoLog.Lines.Clear;
        v.SaveToLines(MemoLog.Lines);
        LblCheckSummary.Caption := LclText(v.Summary);
        if not v.Ok then
          raise Exception.Create('validation failed: ' + v.Errors[0]);
        msg := LclCat('RESULT: PASS project=', ExtractFileName(ExcludeTrailingPathDelimiter(SmokeDir)));
        msg := LclCat(msg, ' tree=');
        msg := LclCat(msg, IntToStr(TreeProject.Items.Count));
        msg := LclCat(msg, ' summary=');
        msg := LclCat(msg, LclText(v.Summary));
      finally
        v.Free;
      end;
    except
      on E: Exception do
        msg := 'RESULT: FAIL error=' + E.Message;
    end;
  finally
    res.Add(msg);
    if SmokeResultFile <> '' then
      res.SaveToFile(SmokeResultFile);
    res.Free;
  end;
end;

procedure TMainForm.TimerSmokeTimer(Sender: TObject);
begin
  TimerSmoke.Enabled := False;
  try
    RunSmoke;
  finally
    Close;
  end;
end;

end.