unit zcontext_editor.main;

{ zContextEngine v2 desktop editor (Lazarus/FPC LCL).

  The visible layout lives in zcontext_editor.main.lfm and follows the legacy
  TextGame Context Editor form: Context / Task TreeViews with colour-coded
  nodes and jump hints, click-to-preview, double-click modal property/script
  editing, Number / Code House / Resource File lists, Module information,
  a bottom log pane and File/Compile menus. All model access goes through
  Z.ContextEngine.V2 and Z.ContextEditor.Core. }

{$mode delphi}{$H+}{$CODEPAGE UTF8}

interface

uses
  SysUtils, Classes, Variants, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ComCtrls, ExtCtrls, Menus,
  Z.ContextEngine.V2, Z.ContextEditor.Core, zcontext_editor.itemdialog;

type
  TContextSel = class
  public
    Node: TV2Node;
  end;

  TTaskSel = class
  public
    Task: TV2Task;
  end;

  TMainForm = class(TForm)
    MainMenu: TMainMenu;
    MenuFile: TMenuItem;
    MenuItemFileNew: TMenuItem;
    MenuItemFileOpen: TMenuItem;
    MenuItemFileSave: TMenuItem;
    MenuItemFileSaveAs: TMenuItem;
    MenuItemFileSep1: TMenuItem;
    MenuItemFileExit: TMenuItem;
    MenuCompile: TMenuItem;
    MenuItemCompileScript: TMenuItem;
    MenuItemCompileCleanCache: TMenuItem;
    MenuItemCompileValidate: TMenuItem;
    MenuItemCompileSimulate: TMenuItem;
    MenuItemCompilePack: TMenuItem;
    MenuItemCompileGenerateScript: TMenuItem;
    MenuItemCompileMacroInfo: TMenuItem;
    MenuItemCompileSep1: TMenuItem;
    MenuItemCompileExportTrans: TMenuItem;
    MenuItemCompileImportTrans: TMenuItem;
    LogPanel: TPanel;
    LblLogTitle: TLabel;
    MemoLog: TMemo;
    StatusBar: TStatusBar;
    PageMain: TPageControl;
    TabContext: TTabSheet;
    BarContext: TPanel;
    BtnNewNode: TButton;
    BtnPropNode: TButton;
    BtnNodeUp: TButton;
    BtnNodeDown: TButton;
    BtnDeleteNode: TButton;
    BtnExpandAll: TButton;
    BtnCollapseAll: TButton;
    BtnNodeScript: TButton;
    PanelContextLeft: TPanel;
    TreeContext: TTreeView;
    SplitterContext: TSplitter;
    PanelContextPreview: TPanel;
    LblContextPreview: TLabel;
    MemoContextPreview: TMemo;
    TabTask: TTabSheet;
    BarTask: TPanel;
    BtnNewTask: TButton;
    BtnPropTask: TButton;
    BtnTaskUp: TButton;
    BtnTaskDown: TButton;
    BtnDeleteTask: TButton;
    BtnTaskScript: TButton;
    PanelTaskLeft: TPanel;
    TreeTask: TTreeView;
    SplitterTask: TSplitter;
    PanelTaskPreview: TPanel;
    LblTaskPreview: TLabel;
    MemoTaskPreview: TMemo;
    TabNumber: TTabSheet;
    BarNumber: TPanel;
    LblNumberFilter: TLabel;
    EdNumberFilter: TEdit;
    BtnNewNumber: TButton;
    BtnPropNumber: TButton;
    BtnDeleteNumber: TButton;
    BtnNumberUp: TButton;
    BtnNumberDown: TButton;
    PanelNumberLeft: TPanel;
    ListNumbers: TListView;
    SplitterNumber: TSplitter;
    PanelNumberPreview: TPanel;
    MemoNumberPreview: TMemo;
    TabCodeHouse: TTabSheet;
    BarCode: TPanel;
    BtnNewCode: TButton;
    BtnPropCode: TButton;
    BtnDeleteCode: TButton;
    BtnCodeScript: TButton;
    PanelCodeLeft: TPanel;
    ListCode: TListView;
    SplitterCode: TSplitter;
    PanelCodePreview: TPanel;
    MemoCodePreview: TMemo;
    TabResource: TTabSheet;
    BarResource: TPanel;
    BtnAddResource: TButton;
    BtnDeleteResource: TButton;
    BtnRefreshResource: TButton;
    PanelResourceLeft: TPanel;
    ListResources: TListView;
    SplitterResource: TSplitter;
    PanelResourcePreview: TPanel;
    MemoResourcePreview: TMemo;
    TabModule: TTabSheet;
    PanelModule: TPanel;
    LblModTitle: TLabel;
    EdTitle: TEdit;
    LblModPrefix: TLabel;
    EdPrefix: TEdit;
    LblModAuthor: TLabel;
    EdAuthor: TEdit;
    LblModWeb: TLabel;
    EdWeb: TEdit;
    LblModWelcome: TLabel;
    MemoWelcome: TMemo;
    ChkLicenseActivated: TCheckBox;
    LblModLicenseTitle: TLabel;
    EdLicenseTitle: TEdit;
    LblModLicenseText: TLabel;
    MemoLicenseText: TMemo;
    BtnApplyModule: TButton;
    SelectProjectDialog: TSelectDirectoryDialog;
    SavePackDialog: TSaveDialog;
    OpenResDialog: TOpenDialog;
    ContextNodePopup: TPopupMenu;
    PMContextNew: TMenuItem;
    PMContextProp: TMenuItem;
    PMContextUp: TMenuItem;
    PMContextDown: TMenuItem;
    PMContextDelete: TMenuItem;
    PMContextExpand: TMenuItem;
    PMContextCollapse: TMenuItem;
    TaskPopup: TPopupMenu;
    PMTaskNew: TMenuItem;
    PMTaskProp: TMenuItem;
    PMTaskUp: TMenuItem;
    PMTaskDown: TMenuItem;
    PMTaskDelete: TMenuItem;
    NewNodePopup: TPopupMenu;
    PMNewInteractive: TMenuItem;
    PMNewInteractiveSub: TMenuItem;
    PMNewPopupBack: TMenuItem;
    PMNewIntroduce: TMenuItem;
    PMNewContainer: TMenuItem;
    TimerSmoke: TTimer;

    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure MenuItemFileNewClick(Sender: TObject);
    procedure MenuItemFileOpenClick(Sender: TObject);
    procedure MenuItemFileSaveClick(Sender: TObject);
    procedure MenuItemFileSaveAsClick(Sender: TObject);
    procedure MenuItemFileExitClick(Sender: TObject);
    procedure MenuItemCompileScriptClick(Sender: TObject);
    procedure MenuItemCompileCleanCacheClick(Sender: TObject);
    procedure MenuItemCompileValidateClick(Sender: TObject);
    procedure MenuItemCompileSimulateClick(Sender: TObject);
    procedure MenuItemCompilePackClick(Sender: TObject);
    procedure MenuItemCompileGenerateScriptClick(Sender: TObject);
    procedure MenuItemCompileMacroInfoClick(Sender: TObject);
    procedure MenuItemCompileExportTransClick(Sender: TObject);
    procedure MenuItemCompileImportTransClick(Sender: TObject);
    procedure BtnNewNodeClick(Sender: TObject);
    procedure BtnPropNodeClick(Sender: TObject);
    procedure BtnNodeUpClick(Sender: TObject);
    procedure BtnNodeDownClick(Sender: TObject);
    procedure BtnDeleteNodeClick(Sender: TObject);
    procedure BtnExpandAllClick(Sender: TObject);
    procedure BtnCollapseAllClick(Sender: TObject);
    procedure BtnNodeScriptClick(Sender: TObject);
    procedure ContextTreeSelectionChanged(Sender: TObject);
    procedure ContextTreeDblClick(Sender: TObject);
    procedure ContextPopupPopup(Sender: TObject);
    procedure PMContextNewClick(Sender: TObject);
    procedure PMContextPropClick(Sender: TObject);
    procedure PMContextUpClick(Sender: TObject);
    procedure PMContextDownClick(Sender: TObject);
    procedure PMContextDeleteClick(Sender: TObject);
    procedure PMContextExpandClick(Sender: TObject);
    procedure PMContextCollapseClick(Sender: TObject);
    procedure BtnNewTaskClick(Sender: TObject);
    procedure BtnPropTaskClick(Sender: TObject);
    procedure BtnTaskUpClick(Sender: TObject);
    procedure BtnTaskDownClick(Sender: TObject);
    procedure BtnDeleteTaskClick(Sender: TObject);
    procedure BtnTaskScriptClick(Sender: TObject);
    procedure TaskTreeSelectionChanged(Sender: TObject);
    procedure TaskTreeDblClick(Sender: TObject);
    procedure TaskPopupPopup(Sender: TObject);
    procedure PMTaskNewClick(Sender: TObject);
    procedure PMTaskPropClick(Sender: TObject);
    procedure PMTaskUpClick(Sender: TObject);
    procedure PMTaskDownClick(Sender: TObject);
    procedure PMTaskDeleteClick(Sender: TObject);
    procedure NumberFilterChanged(Sender: TObject);
    procedure BtnNewNumberClick(Sender: TObject);
    procedure BtnPropNumberClick(Sender: TObject);
    procedure BtnDeleteNumberClick(Sender: TObject);
    procedure BtnNumberUpClick(Sender: TObject);
    procedure BtnNumberDownClick(Sender: TObject);
    procedure NumberSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure NumberListDblClick(Sender: TObject);
    procedure BtnNewCodeClick(Sender: TObject);
    procedure BtnPropCodeClick(Sender: TObject);
    procedure BtnDeleteCodeClick(Sender: TObject);
    procedure BtnCodeScriptClick(Sender: TObject);
    procedure CodeListSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure CodeListDblClick(Sender: TObject);
    procedure BtnAddResourceClick(Sender: TObject);
    procedure BtnDeleteResourceClick(Sender: TObject);
    procedure BtnRefreshResourceClick(Sender: TObject);
    procedure ResourceListSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure ModuleChanged(Sender: TObject);
    procedure BtnApplyModuleClick(Sender: TObject);
    procedure NewNodePopupPopup(Sender: TObject);
    procedure NewNodeClassClick(Sender: TObject);
    procedure TimerSmokeTimer(Sender: TObject);
  private
    FProject: TV2Project;
    FProjectDir: UTF8String;
    FHasProject: Boolean;
    FDirty: Boolean;
    FSmokeMode: Boolean;
    FLoadingTree: Boolean;
    FLoadingLists: Boolean;
    FLoadingModule: Boolean;
    FContextNode: TV2Node;
    FTaskNode: TV2Task;
    FNumber: TV2Number;
    FCodeIdx: Integer;
    FResName: UTF8String;
    FContextSels: TList;
    FTaskSels: TList;
    FNumberView: TList;
    FLastStatus: string;

    procedure SetStatus(const s: string);
    procedure LogLine(const s: string);
    procedure UpdateFormCaption;
    procedure ClearContextSels;
    procedure ClearTaskSels;
    procedure ClearProjectState;
    procedure LoadModuleInfo;
    procedure ApplyModuleInfo;
    procedure UpdateContextPreview;
    procedure UpdateTaskPreview;
    procedure UpdateNumberPreview;
    procedure UpdateCodePreview;
    procedure UpdateResourcePreview;
    procedure RebuildContextTree;
    procedure AddContextTree(ParentItem: TTreeNode; N: TV2Node; Depth: Integer);
    procedure RebuildTaskTree;
    procedure AddTaskTree(ParentItem: TTreeNode; T: TV2Task; Depth: Integer);
    procedure RebuildNumberList;
    procedure RebuildCodeList;
    procedure RebuildResourceList;
    procedure RebuildAll;
    function FindContextItem(N: TV2Node): TTreeNode;
    function FindTaskItem(T: TV2Task): TTreeNode;
    function ContextCaption(N: TV2Node): string;
    function TaskCaption(T: TV2Task): string;
    procedure ContextTreeCustomDraw(Sender: TCustomTreeView; Node: TTreeNode;
      State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure TaskTreeCustomDraw(Sender: TCustomTreeView; Node: TTreeNode;
      State: TCustomDrawState; var DefaultDraw: Boolean);
    function OpenNodeDialog(AFocusScript: Boolean): Boolean;
    function OpenTaskDialog(AFocusScript: Boolean): Boolean;
    function OpenNumberDialog(AFocusScript: Boolean): Boolean;
    function OpenCodeDialog: Boolean;
    procedure ItemDialogChanged(Sender: TObject);
    procedure SelectContextNode(N: TV2Node);
    procedure SelectTaskNode(T: TV2Task);
    procedure SelectNumberPtr(Num: TV2Number);
    procedure SelectCodeIndex(Idx: Integer);
    function ConfirmDiscard: Boolean;
    function ConfirmAction(const Msg: string): Boolean;
    function SaveProject: Boolean;
    function SaveProjectAs: Boolean;
    function LoadProjectDir(const Dir: string; Quiet: Boolean): Boolean;
    function RunValidationToLog: Boolean;
    procedure LaunchRunner;
    function AllowedNodeClasses(Parent: TV2Node; L: TStringList): Boolean;
    function FindNodePlacement(Target: TV2Node; out Parent: TV2Node; out Index: Integer): Boolean;
    function FindTaskPlacement(Target: TV2Task; out Parent: TV2Task; out Index: Integer): Boolean;
    procedure MoveContextNode(Delta: Integer);
    procedure MoveTaskNode(Delta: Integer);
    procedure ExpandContextSubtree(AExpand: Boolean);
    procedure GenerateScriptTemplateForCurrent;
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

function FindFirstInteractive(P: TV2Project): TV2Node;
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
  if (P <> nil) and (P.Root <> nil) then
    Walk(P.Root);
  Result := found;
end;

function CountNodesIn(N: TV2Node): Integer;
var
  i: Integer;
begin
  Result := 0;
  if N = nil then
    Exit;
  Inc(Result);
  for i := 0 to N.Children.Count - 1 do
    Inc(Result, CountNodesIn(TV2Node(N.Children[i])));
end;

function CountTasksIn(T: TV2Task): Integer;
var
  i: Integer;
begin
  Result := 0;
  if T = nil then
    Exit;
  Inc(Result);
  for i := 0 to T.Children.Count - 1 do
    Inc(Result, CountTasksIn(TV2Task(T.Children[i])));
end;

function FirstLineOf(const s: string): string;
var
  p: Integer;
begin
  Result := s;
  p := Pos(#13, Result);
  if p > 0 then Result := Copy(Result, 1, p - 1);
  p := Pos(#10, Result);
  if p > 0 then Result := Copy(Result, 1, p - 1);
  if Length(Result) > 80 then
    Result := Copy(Result, 1, 80) + '…';
end;

function IsTextResourceName(const Name: string): Boolean;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(Name));
  Result := (e = '.txt') or (e = '.md') or (e = '.json') or (e = '.pas') or
    (e = '.ini') or (e = '.cfg') or (e = '.xml') or (e = '.csv') or
    (e = '.yaml') or (e = '.yml') or (e = '.log') or (e = '.js') or
    (e = '.html') or (e = '.htm') or (e = '.css');
end;

{ ============================== TMainForm ================================= }

procedure TMainForm.FormCreate(Sender: TObject);
begin
  FContextSels := TList.Create;
  FTaskSels := TList.Create;
  FNumberView := TList.Create;
  FProject := nil;
  FProjectDir := '';
  FHasProject := False;
  FDirty := False;
  FSmokeMode := False;
  FLoadingTree := False;
  FLoadingLists := False;
  FLoadingModule := False;
  FContextNode := nil;
  FTaskNode := nil;
  FNumber := nil;
  FCodeIdx := -1;
  FResName := '';
  FLastStatus := '就绪';
  TreeContext.OnCustomDrawItem := ContextTreeCustomDraw;
  TreeTask.OnCustomDrawItem := TaskTreeCustomDraw;
  LoadModuleInfo;
  UpdateFormCaption;
  SetStatus('就绪');
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  ClearContextSels;
  ClearTaskSels;
  FNumberView.Clear;
  FContextSels.Free;
  FTaskSels.Free;
  FNumberView.Free;
  FProject.Free;
  FProject := nil;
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
  FLastStatus := s;
  if Assigned(StatusBar) then
    StatusBar.SimpleText := s;
end;

procedure TMainForm.LogLine(const s: string);
begin
  if Assigned(MemoLog) then
  begin
    MemoLog.Lines.Add(FormatDateTime('[hh:nn:ss] ', Now) + s);
    MemoLog.SelStart := Length(MemoLog.Text);
    MemoLog.SelLength := 0;
  end;
end;

procedure TMainForm.UpdateFormCaption;
var
  s: string;
begin
  if FHasProject and (FProject <> nil) then
  begin
    s := 'Z Context 对话引擎编辑器 - ' + LclText(FProject.Title);
    if FProjectDir <> '' then
      s := s + ' [' + ExtractFileName(ExcludeTrailingPathDelimiter(string(FProjectDir))) + ']';
    if FDirty then
      s := s + ' *';
  end
  else
    s := 'Z Context 对话引擎编辑器';
  Caption := s;
end;

procedure TMainForm.ClearContextSels;
var
  i: Integer;
begin
  if FContextSels <> nil then
  begin
    for i := 0 to FContextSels.Count - 1 do
      TObject(FContextSels[i]).Free;
    FContextSels.Clear;
  end;
end;

procedure TMainForm.ClearTaskSels;
var
  i: Integer;
begin
  if FTaskSels <> nil then
  begin
    for i := 0 to FTaskSels.Count - 1 do
      TObject(FTaskSels[i]).Free;
    FTaskSels.Clear;
  end;
end;

procedure TMainForm.LoadModuleInfo;
begin
  if not Assigned(EdTitle) then
    Exit;
  FLoadingModule := True;
  try
    if FHasProject and (FProject <> nil) then
    begin
      EdTitle.Text := LclText(FProject.Title);
      EdPrefix.Text := LclText(FProject.StateFilePrefix);
      EdAuthor.Text := LclText(FProject.Author);
      EdWeb.Text := LclText(FProject.Web);
      MemoWelcome.Lines.Assign(FProject.Welcome);
      ChkLicenseActivated.Checked := FProject.LicenseActivated;
      EdLicenseTitle.Text := LclText(FProject.LicenseTitle);
      MemoLicenseText.Lines.Assign(FProject.LicenseText);
    end
    else
    begin
      EdTitle.Text := '';
      EdPrefix.Text := '';
      EdAuthor.Text := '';
      EdWeb.Text := '';
      MemoWelcome.Lines.Clear;
      ChkLicenseActivated.Checked := False;
      EdLicenseTitle.Text := '';
      MemoLicenseText.Lines.Clear;
    end;
  finally
    FLoadingModule := False;
  end;
end;

procedure TMainForm.ApplyModuleInfo;
begin
  if FLoadingModule or not FHasProject or (FProject = nil) or not Assigned(EdTitle) then
    Exit;
  FProject.Title := U8Text(EdTitle.Text);
  FProject.StateFilePrefix := U8Text(EdPrefix.Text);
  FProject.Author := U8Text(EdAuthor.Text);
  FProject.Web := U8Text(EdWeb.Text);
  FProject.Welcome.Assign(MemoWelcome.Lines);
  FProject.LicenseActivated := ChkLicenseActivated.Checked;
  FProject.LicenseTitle := U8Text(EdLicenseTitle.Text);
  FProject.LicenseText.Assign(MemoLicenseText.Lines);
end;

procedure TMainForm.ClearProjectState;
begin
  FHasProject := False;
  FDirty := False;
  FContextNode := nil;
  FTaskNode := nil;
  FNumber := nil;
  FCodeIdx := -1;
  FResName := '';
  FLoadingTree := True;
  try
    if Assigned(TreeContext) then
      TreeContext.Items.Clear;
    if Assigned(TreeTask) then
      TreeTask.Items.Clear;
    ClearContextSels;
    ClearTaskSels;
    if Assigned(FNumberView) then
      FNumberView.Clear;
    if Assigned(ListNumbers) then
      ListNumbers.Items.Clear;
    if Assigned(ListCode) then
      ListCode.Items.Clear;
    if Assigned(ListResources) then
      ListResources.Items.Clear;
    if Assigned(MemoContextPreview) then MemoContextPreview.Lines.Clear;
    if Assigned(MemoTaskPreview) then MemoTaskPreview.Lines.Clear;
    if Assigned(MemoNumberPreview) then MemoNumberPreview.Lines.Clear;
    if Assigned(MemoCodePreview) then MemoCodePreview.Lines.Clear;
    if Assigned(MemoResourcePreview) then MemoResourcePreview.Lines.Clear;
  finally
    FLoadingTree := False;
  end;
  FProject.Free;
  FProject := nil;
  FProjectDir := '';
  LoadModuleInfo;
  UpdateFormCaption;
end;

{ ============================== previews ================================= }

procedure TMainForm.UpdateContextPreview;
var
  sl: TStringList;
  n: TV2Node;
  cls: string;
  i: Integer;
begin
  if not Assigned(MemoContextPreview) then Exit;
  sl := TStringList.Create;
  try
    n := FContextNode;
    if (not FHasProject) or (FProject = nil) or (n = nil) then
    begin
      MemoContextPreview.Lines.Clear;
      Exit;
    end;
    cls := string(n.Cls);
    sl.Add('路径: ' + string(PathOfNodeIn(FProject, n)));
    sl.Add('类 Class: ' + cls);
    sl.Add('ID: ' + IntToStr(n.ID));
    sl.Add('文本 Text: ' + LclText(n.Text));
    sl.Add('Expanded: ' + BoolToStr(n.Expanded, True));
    if SameText(cls, 'Root') then
      sl.Add('入口 Entry: ' + LclText(n.Entry))
    else if SameText(cls, 'Interactive') then
    begin
      sl.Add('标题可见 VisibledTitle: ' + BoolToStr(n.VisibledTitle, True));
      sl.Add('触发信息 PrintTriggerInfo: ' + BoolToStr(n.PrintTriggerInfo, True));
      sl.Add('可见文本索引 ActiveOriginTextIndex: ' + IntToStr(n.ActiveOriginTextIndex));
      sl.Add('');
      sl.Add('正文 OriginText:');
      for i := 0 to n.OriginText.Count - 1 do
        sl.Add('  ' + LclText(n.OriginText[i]));
    end
    else if SameText(cls, 'InteractiveSub') then
    begin
      sl.Add('详情 Detail: ' + LclText(n.Detail));
      sl.Add('跳转 Jump: ' + LclText(n.Jump));
      sl.Add('弹窗跳转 UsesPopupJump: ' + BoolToStr(n.UsesPopupJump, True));
      sl.Add('计划跳转 UsedPlanJump: ' + BoolToStr(n.UsedPlanJump, True));
      sl.Add('计划跳转索引 ActivePlanIndex: ' + IntToStr(n.ActivePlanIndex));
      sl.Add('可见 Visible: ' + BoolToStr(n.Visible, True));
      sl.Add('无可见时生效: ' + BoolToStr(n.NoVisibleTimeCanShowEffect, True));
      sl.Add('关联任务进度 ID: ' + IntToStr(n.LinkTaskProgress));
      if n.PlanJumpTable.Count > 0 then
      begin
        sl.Add('');
        sl.Add('计划跳转表 PlanJumpTable:');
        for i := 0 to n.PlanJumpTable.Count - 1 do
          sl.Add('  ' + LclText(n.PlanJumpTable[i]));
      end;
    end
    else if SameText(cls, 'InteractivePopupBack') then
      sl.Add('可见 Visible: ' + BoolToStr(n.Visible, True))
    else if SameText(cls, 'Introduce') then
      sl.Add('引导目标 introduceNode: ' + LclText(n.IntroduceNode));
    if n.Script <> nil then
    begin
      sl.Add('');
      sl.Add('脚本 Active=' + BoolToStr(n.Script.Active, True) +
        ' SymbolName=' + LclText(n.Script.SymbolName));
      for i := 0 to n.Script.Code.Count - 1 do
        sl.Add('  ' + LclText(n.Script.Code[i]));
    end;
    MemoContextPreview.Lines.Assign(sl);
  finally
    sl.Free;
  end;
end;

procedure TMainForm.UpdateTaskPreview;
var
  sl: TStringList;
  t: TV2Task;
  i: Integer;
begin
  if not Assigned(MemoTaskPreview) then Exit;
  sl := TStringList.Create;
  try
    t := FTaskNode;
    if (not FHasProject) or (FProject = nil) or (t = nil) then
    begin
      MemoTaskPreview.Lines.Clear;
      Exit;
    end;
    sl.Add('路径: ' + string(PathOfTaskIn(FProject, t)));
    sl.Add('类 Class: ' + LclText(t.Cls));
    sl.Add('ID: ' + IntToStr(t.ID));
    sl.Add('名称 Name: ' + LclText(t.Name));
    sl.Add('标记 Flag: ' + LclText(t.Flag));
    sl.Add('状态信息 StateInformation: ' + LclText(t.StateInformation));
    sl.Add('Visible=' + BoolToStr(t.Visible, True) +
      ' Extracted=' + BoolToStr(t.Extracted, True) +
      ' Silence=' + BoolToStr(t.Silence, True));
    sl.Add('StateOpened=' + BoolToStr(t.StateOpened, True) +
      ' StateFinished=' + BoolToStr(t.StateFinished, True) +
      ' EnabledTimer=' + BoolToStr(t.EnabledTimer, True));
    sl.Add('TriggerCycle=' + FloatToStr(t.TriggerCycle) +
      ' UsedTime=' + FloatToStr(t.UsedTime));
    sl.Add('');
    sl.Add('任务文本 Text:');
    sl.Add(LclText(t.Text));
    sl.Add('');
    sl.Add('描述 Description:');
    for i := 0 to t.Description.Count - 1 do
      sl.Add('  ' + LclText(t.Description[i]));
    if t.Script <> nil then
    begin
      sl.Add('');
      sl.Add('脚本 Active=' + BoolToStr(t.Script.Active, True) +
        ' SymbolName=' + LclText(t.Script.SymbolName));
      for i := 0 to t.Script.Code.Count - 1 do
        sl.Add('  ' + LclText(t.Script.Code[i]));
    end;
    MemoTaskPreview.Lines.Assign(sl);
  finally
    sl.Free;
  end;
end;

procedure TMainForm.UpdateNumberPreview;
var
  sl: TStringList;
  n: TV2Number;
  i: Integer;
begin
  if not Assigned(MemoNumberPreview) then Exit;
  sl := TStringList.Create;
  try
    n := FNumber;
    if (not FHasProject) or (FProject = nil) or (n = nil) then
    begin
      MemoNumberPreview.Lines.Clear;
      Exit;
    end;
    sl.Add('符号名 SymbolName: ' + LclText(n.SymbolName));
    sl.Add('显示名称 Name: ' + LclText(n.Name));
    sl.Add('初值 Origin: ' + VarToStr(n.Origin));
    sl.Add('当前值 Current: ' + VarToStr(n.Current));
    sl.Add('');
    sl.Add('说明 Description:');
    sl.Add(LclText(n.Description));
    sl.Add('');
    sl.Add('详细说明 DetailDescription:');
    sl.Add(LclText(n.DetailDescription));
    if n.Script <> nil then
    begin
      sl.Add('');
      sl.Add('脚本 Active=' + BoolToStr(n.Script.Active, True) +
        ' SymbolName=' + LclText(n.Script.SymbolName));
      for i := 0 to n.Script.Code.Count - 1 do
        sl.Add('  ' + LclText(n.Script.Code[i]));
    end;
    MemoNumberPreview.Lines.Assign(sl);
  finally
    sl.Free;
  end;
end;

procedure TMainForm.UpdateCodePreview;
var
  sl: TStringList;
  u: TV2ScriptUnit;
  i: Integer;
begin
  if not Assigned(MemoCodePreview) then Exit;
  if (not FHasProject) or (FProject = nil) or (FCodeIdx < 0) or
     (FCodeIdx >= FProject.ScriptUnits.Count) then
  begin
    MemoCodePreview.Lines.Clear;
    Exit;
  end;
  u := TV2ScriptUnit(FProject.ScriptUnits[FCodeIdx]);
  sl := TStringList.Create;
  try
    sl.Add('// Script Unit: ' + LclText(u.Name) + ' (Z.PascalScript)');
    sl.Add('');
    for i := 0 to u.Source.Count - 1 do
      sl.Add(LclText(u.Source[i]));
    MemoCodePreview.Lines.Assign(sl);
  finally
    sl.Free;
  end;
end;

procedure TMainForm.UpdateResourcePreview;
var
  sl: TStringList;
  path: string;
  fs: TFileStream;
  size: Int64;
  buf: string;
  n: Integer;
begin
  if not Assigned(MemoResourcePreview) then Exit;
  sl := TStringList.Create;
  try
    if (not FHasProject) or (FProject = nil) or (FResName = '') then
    begin
      MemoResourcePreview.Lines.Clear;
      Exit;
    end;
    path := string(FProjectDir) + 'resources' + PathDelim + string(FResName);
    sl.Add('资源文件: ' + LclText(FResName));
    sl.Add('相对路径: resources/' + LclText(FResName));
    sl.Add('完整路径: ' + path);
    if not FileExists(path) then
      sl.Add('状态: 缺失')
    else
    begin
      fs := TFileStream.Create(path, fmOpenRead or fmShareDenyWrite);
      try
        size := fs.Size;
        sl.Add('状态: 存在');
        sl.Add('大小: ' + IntToStr(size) + ' 字节');
        if IsTextResourceName(string(FResName)) and (size > 0) then
        begin
          sl.Add('');
          sl.Add('--- 文本预览 ---');
          if size > 65536 then
            n := 65536
          else
            n := Integer(size);
          SetLength(buf, n);
          fs.ReadBuffer(buf[1], n);
          sl.Add(buf);
        end;
      finally
        fs.Free;
      end;
    end;
    MemoResourcePreview.Lines.Assign(sl);
  finally
    sl.Free;
  end;
end;

{ ============================== tree building ============================= }

function TMainForm.ContextCaption(N: TV2Node): string;
var
  cls, t: string;
  target: TV2Node;
begin
  cls := string(N.Cls);
  Result := '(' + cls + ') ' + LclText(N.Text);
  if SameText(cls, 'InteractiveSub') then
  begin
    if N.Detail <> '' then
      Result := Result + ' [' + LclText(N.Detail) + ']';
    if N.Jump <> '' then
    begin
      target := FindNodeByPath(FProject, N.Jump);
      if target <> nil then
        t := LclText(target.Text)
      else
        t := LclText(N.Jump);
      if Length(t) > 30 then
        t := Copy(t, 1, 30) + '…';
      if N.UsesPopupJump then
        Result := Result + ' <popup jump ' + t + '>'
      else if N.UsedPlanJump then
        Result := Result + ' <jump plan table: index = ' + IntToStr(N.ActivePlanIndex) + '>'
      else
        Result := Result + ' <jump ' + t + '>';
    end;
  end
  else if SameText(cls, 'Introduce') and (N.IntroduceNode <> '') then
  begin
    target := FindNodeByPath(FProject, N.IntroduceNode);
    if target <> nil then
      t := LclText(target.Text)
    else
      t := LclText(N.IntroduceNode);
    if Length(t) > 30 then
      t := Copy(t, 1, 30) + '…';
    Result := Result + '  -= Introduce ' + t + ' =-';
  end;
end;

function TMainForm.TaskCaption(T: TV2Task): string;
begin
  Result := '(' + LclText(T.Cls) + ') ' + LclText(T.Name);
end;

procedure TMainForm.AddContextTree(ParentItem: TTreeNode; N: TV2Node; Depth: Integer);
var
  sel: TContextSel;
  tn: TTreeNode;
  i: Integer;
begin
  sel := TContextSel.Create;
  sel.Node := N;
  FContextSels.Add(sel);
  if ParentItem = nil then
    tn := TreeContext.Items.AddObject(nil, ContextCaption(N), sel)
  else
    tn := TreeContext.Items.AddChildObject(ParentItem, ContextCaption(N), sel);
  for i := 0 to N.Children.Count - 1 do
    AddContextTree(tn, TV2Node(N.Children[i]), Depth + 1);
  if (Depth = 0) or N.Expanded then
    tn.Expand(False);
end;

function TMainForm.FindContextItem(N: TV2Node): TTreeNode;
var
  i: Integer;
begin
  Result := nil;
  if N = nil then Exit;
  for i := 0 to TreeContext.Items.Count - 1 do
    if (TreeContext.Items[i].Data <> nil) and
       (TContextSel(TreeContext.Items[i].Data).Node = N) then
      Exit(TreeContext.Items[i]);
end;

procedure TMainForm.RebuildContextTree;
var
  tn: TTreeNode;
begin
  FLoadingTree := True;
  try
    TreeContext.Items.BeginUpdate;
    try
      TreeContext.Items.Clear;
      ClearContextSels;
      if FHasProject and (FProject <> nil) and (FProject.Root <> nil) then
        AddContextTree(nil, FProject.Root, 0);
      tn := FindContextItem(FContextNode);
      if (tn = nil) and FHasProject and (FProject <> nil) then
        tn := FindContextItem(FProject.Root);
      if tn <> nil then
      begin
        TreeContext.Selected := tn;
        FContextNode := TContextSel(tn.Data).Node;
        tn.MakeVisible;
      end
      else
        FContextNode := nil;
    finally
      TreeContext.Items.EndUpdate;
    end;
  finally
    FLoadingTree := False;
  end;
  UpdateContextPreview;
end;

procedure TMainForm.AddTaskTree(ParentItem: TTreeNode; T: TV2Task; Depth: Integer);
var
  sel: TTaskSel;
  tn: TTreeNode;
  i: Integer;
begin
  sel := TTaskSel.Create;
  sel.Task := T;
  FTaskSels.Add(sel);
  if ParentItem = nil then
    tn := TreeTask.Items.AddObject(nil, TaskCaption(T), sel)
  else
    tn := TreeTask.Items.AddChildObject(ParentItem, TaskCaption(T), sel);
  for i := 0 to T.Children.Count - 1 do
    AddTaskTree(tn, TV2Task(T.Children[i]), Depth + 1);
  if Depth = 0 then
    tn.Expand(False);
end;

function TMainForm.FindTaskItem(T: TV2Task): TTreeNode;
var
  i: Integer;
begin
  Result := nil;
  if T = nil then Exit;
  for i := 0 to TreeTask.Items.Count - 1 do
    if (TreeTask.Items[i].Data <> nil) and
       (TTaskSel(TreeTask.Items[i].Data).Task = T) then
      Exit(TreeTask.Items[i]);
end;

procedure TMainForm.RebuildTaskTree;
var
  tn: TTreeNode;
begin
  FLoadingTree := True;
  try
    TreeTask.Items.BeginUpdate;
    try
      TreeTask.Items.Clear;
      ClearTaskSels;
      if FHasProject and (FProject <> nil) and (FProject.TaskRoot <> nil) then
        AddTaskTree(nil, FProject.TaskRoot, 0);
      tn := FindTaskItem(FTaskNode);
      if (tn = nil) and FHasProject and (FProject <> nil) then
        tn := FindTaskItem(FProject.TaskRoot);
      if tn <> nil then
      begin
        TreeTask.Selected := tn;
        FTaskNode := TTaskSel(tn.Data).Task;
        tn.MakeVisible;
      end
      else
        FTaskNode := nil;
    finally
      TreeTask.Items.EndUpdate;
    end;
  finally
    FLoadingTree := False;
  end;
  UpdateTaskPreview;
end;

procedure TMainForm.ContextTreeCustomDraw(Sender: TCustomTreeView;
  Node: TTreeNode; State: TCustomDrawState; var DefaultDraw: Boolean);
var
  n: TV2Node;
  cls: string;
begin
  DefaultDraw := True;
  if (Node = nil) or (Node.Data = nil) then Exit;
  n := TContextSel(Node.Data).Node;
  if n = nil then Exit;
  Sender.Canvas.Font.Style := [];
  Sender.Canvas.Font.Color := clBlack;
  cls := string(n.Cls);
  if SameText(cls, 'Root') then
  begin
    Sender.Canvas.Font.Color := clRed;
    Sender.Canvas.Font.Style := [fsBold];
  end
  else if SameText(cls, 'Interactive') then
  begin
    Sender.Canvas.Font.Color := clGreen;
    Sender.Canvas.Font.Style := [fsBold];
  end
  else if SameText(cls, 'InteractiveSub') then
  begin
    if n.UsesPopupJump then
    begin
      Sender.Canvas.Font.Color := clRed;
      Sender.Canvas.Font.Style := [fsBold];
    end
    else if n.UsedPlanJump then
    begin
      Sender.Canvas.Font.Color := clBlue;
      Sender.Canvas.Font.Style := [fsBold];
    end
    else
      Sender.Canvas.Font.Color := clMaroon;
  end
  else if SameText(cls, 'Container') then
  begin
    Sender.Canvas.Font.Color := clGray;
    Sender.Canvas.Font.Style := [fsBold];
  end
  else if SameText(cls, 'Introduce') then
  begin
    Sender.Canvas.Font.Color := clGray;
    Sender.Canvas.Font.Style := [fsItalic];
  end;
end;

procedure TMainForm.TaskTreeCustomDraw(Sender: TCustomTreeView;
  Node: TTreeNode; State: TCustomDrawState; var DefaultDraw: Boolean);
var
  t: TV2Task;
begin
  DefaultDraw := True;
  if (Node = nil) or (Node.Data = nil) then Exit;
  t := TTaskSel(Node.Data).Task;
  if t = nil then Exit;
  Sender.Canvas.Font.Style := [];
  Sender.Canvas.Font.Color := clBlack;
  if SameText(string(t.Cls), '!Base') then
  begin
    Sender.Canvas.Font.Color := clTeal;
    Sender.Canvas.Font.Style := [fsBold];
  end
  else if SameText(string(t.Cls), 'ClockTimeBase') then
    Sender.Canvas.Font.Color := clBlue;
end;

{ ============================== list building ============================= }

procedure TMainForm.RebuildNumberList;
var
  i, idx: Integer;
  n: TV2Number;
  item: TListItem;
  filter: string;
  hay: string;
  scriptTag: string;
begin
  if not Assigned(ListNumbers) then Exit;
  FLoadingLists := True;
  try
    ListNumbers.Items.BeginUpdate;
    try
      ListNumbers.Items.Clear;
      FNumberView.Clear;
      if FHasProject and (FProject <> nil) then
      begin
        filter := LowerCase(Trim(EdNumberFilter.Text));
        for i := 0 to FProject.Numbers.Count - 1 do
        begin
          n := TV2Number(FProject.Numbers[i]);
          hay := LowerCase(LclText(n.Name) + ' ' + LclText(n.SymbolName) + ' ' +
            LclText(n.Description));
          if (filter <> '') and (Pos(filter, hay) = 0) then
            Continue;
          item := ListNumbers.Items.Add;
          item.Caption := LclText(n.Name);
          item.SubItems.Add(LclText(n.SymbolName));
          if n.Script <> nil then
          begin
            if n.Script.Active then
              scriptTag := 'Active'
            else
              scriptTag := '-';
            if Trim(LclText(n.Script.SymbolName)) <> '' then
              scriptTag := scriptTag + ' / ' + Trim(LclText(n.Script.SymbolName));
          end
          else
            scriptTag := '-';
          item.SubItems.Add(scriptTag);
          item.SubItems.Add(FirstLineOf(LclText(n.Description)));
          FNumberView.Add(n);
        end;
      end;
      idx := -1;
      if FNumber <> nil then
        for i := 0 to FNumberView.Count - 1 do
          if FNumberView[i] = FNumber then
          begin
            idx := i;
            Break;
          end;
      if idx >= 0 then
      begin
        ListNumbers.ItemIndex := idx;
        ListNumbers.Items[idx].Selected := True;
      end
      else
        FNumber := nil;
    finally
      ListNumbers.Items.EndUpdate;
    end;
  finally
    FLoadingLists := False;
  end;
  UpdateNumberPreview;
end;

procedure TMainForm.RebuildCodeList;
var
  i, idx: Integer;
  u: TV2ScriptUnit;
  item: TListItem;
begin
  if not Assigned(ListCode) then Exit;
  FLoadingLists := True;
  try
    ListCode.Items.BeginUpdate;
    try
      ListCode.Items.Clear;
      if FHasProject and (FProject <> nil) then
      begin
        for i := 0 to FProject.ScriptUnits.Count - 1 do
        begin
          u := TV2ScriptUnit(FProject.ScriptUnits[i]);
          item := ListCode.Items.Add;
          item.Caption := LclText(u.Name);
          item.SubItems.Add('Z.PascalScript');
          item.SubItems.Add(IntToStr(u.Source.Count));
        end;
      end;
      if (FCodeIdx >= 0) and (FCodeIdx < ListCode.Items.Count) then
      begin
        ListCode.ItemIndex := FCodeIdx;
        ListCode.Items[FCodeIdx].Selected := True;
      end
      else
        FCodeIdx := -1;
    finally
      ListCode.Items.EndUpdate;
    end;
  finally
    FLoadingLists := False;
  end;
  UpdateCodePreview;
end;

procedure TMainForm.RebuildResourceList;
var
  i, idx: Integer;
  item: TListItem;
  path: string;
  rn: string;
begin
  if not Assigned(ListResources) then Exit;
  FLoadingLists := True;
  try
    ListResources.Items.BeginUpdate;
    try
      ListResources.Items.Clear;
      idx := -1;
      if FHasProject and (FProject <> nil) then
      begin
        for i := 0 to FProject.ResourceNames.Count - 1 do
        begin
          rn := LclText(UTF8String(FProject.ResourceNames[i]));
          path := string(FProjectDir) + 'resources' + PathDelim + rn;
          item := ListResources.Items.Add;
          item.Caption := rn;
          if FileExists(path) then
            item.SubItems.Add('存在')
          else
            item.SubItems.Add('缺失');
          item.SubItems.Add('resources/' + rn);
          if (Length(FResName) > 0) and SameText(string(FResName), rn) then
            idx := i;
        end;
      end;
      if idx >= 0 then
      begin
        ListResources.ItemIndex := idx;
        ListResources.Items[idx].Selected := True;
      end
      else if FResName <> '' then
      begin
        FResName := '';
      end;
    finally
      ListResources.Items.EndUpdate;
    end;
  finally
    FLoadingLists := False;
  end;
  UpdateResourcePreview;
end;

procedure TMainForm.RebuildAll;
begin
  RebuildContextTree;
  RebuildTaskTree;
  RebuildNumberList;
  RebuildCodeList;
  RebuildResourceList;
  UpdateContextPreview;
  UpdateTaskPreview;
  UpdateNumberPreview;
  UpdateCodePreview;
  UpdateResourcePreview;
  UpdateFormCaption;
end;

{ ============================== selections =============================== }

procedure TMainForm.SelectContextNode(N: TV2Node);
var
  tn: TTreeNode;
begin
  FContextNode := N;
  tn := FindContextItem(N);
  if tn <> nil then
  begin
    FLoadingTree := True;
    try
      TreeContext.Selected := tn;
      tn.MakeVisible;
    finally
      FLoadingTree := False;
    end;
  end;
  UpdateContextPreview;
end;

procedure TMainForm.SelectTaskNode(T: TV2Task);
var
  tn: TTreeNode;
begin
  FTaskNode := T;
  tn := FindTaskItem(T);
  if tn <> nil then
  begin
    FLoadingTree := True;
    try
      TreeTask.Selected := tn;
      tn.MakeVisible;
    finally
      FLoadingTree := False;
    end;
  end;
  UpdateTaskPreview;
end;

procedure TMainForm.SelectNumberPtr(Num: TV2Number);
begin
  FNumber := Num;
  RebuildNumberList;
end;

procedure TMainForm.SelectCodeIndex(Idx: Integer);
begin
  FCodeIdx := Idx;
  RebuildCodeList;
end;

procedure TMainForm.ContextTreeSelectionChanged(Sender: TObject);
begin
  if FLoadingTree or not FHasProject then Exit;
  if (TreeContext.Selected <> nil) and (TreeContext.Selected.Data <> nil) then
  begin
    FContextNode := TContextSel(TreeContext.Selected.Data).Node;
    UpdateContextPreview;
    if FContextNode <> nil then
      SetStatus('选中 Context 节点：' + LclText(PathOfNodeIn(FProject, FContextNode)));
  end;
end;

procedure TMainForm.ContextTreeDblClick(Sender: TObject);
begin
  if not FHasProject or (FContextNode = nil) then Exit;
  OpenNodeDialog(False);
end;

procedure TMainForm.TaskTreeSelectionChanged(Sender: TObject);
begin
  if FLoadingTree or not FHasProject then Exit;
  if (TreeTask.Selected <> nil) and (TreeTask.Selected.Data <> nil) then
  begin
    FTaskNode := TTaskSel(TreeTask.Selected.Data).Task;
    UpdateTaskPreview;
    if FTaskNode <> nil then
      SetStatus('选中 Task：' + LclText(PathOfTaskIn(FProject, FTaskNode)));
  end;
end;

procedure TMainForm.TaskTreeDblClick(Sender: TObject);
begin
  if not FHasProject or (FTaskNode = nil) then Exit;
  OpenTaskDialog(False);
end;

procedure TMainForm.NumberSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if FLoadingLists or not FHasProject then Exit;
  if Selected and (Item <> nil) and (Item.Index >= 0) and (Item.Index < FNumberView.Count) then
  begin
    FNumber := TV2Number(FNumberView[Item.Index]);
    UpdateNumberPreview;
    if FNumber <> nil then
      SetStatus('选中数值模块：' + LclText(FNumber.SymbolName));
  end;
end;

procedure TMainForm.NumberListDblClick(Sender: TObject);
begin
  if not FHasProject or (FNumber = nil) then Exit;
  OpenNumberDialog(False);
end;

procedure TMainForm.CodeListSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if FLoadingLists or not FHasProject then Exit;
  if Selected and (Item <> nil) then
  begin
    FCodeIdx := Item.Index;
    UpdateCodePreview;
    if (FCodeIdx >= 0) and (FCodeIdx < FProject.ScriptUnits.Count) then
      SetStatus('选中脚本库单元：' + LclText(TV2ScriptUnit(FProject.ScriptUnits[FCodeIdx]).Name));
  end;
end;

procedure TMainForm.CodeListDblClick(Sender: TObject);
begin
  if not FHasProject or (FCodeIdx < 0) then Exit;
  OpenCodeDialog;
end;

procedure TMainForm.ResourceListSelectionChanged(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if FLoadingLists or not FHasProject then Exit;
  if Selected and (Item <> nil) and (Item.Index >= 0) and
     (Item.Index < FProject.ResourceNames.Count) then
  begin
    FResName := UTF8String(FProject.ResourceNames[Item.Index]);
    UpdateResourcePreview;
    SetStatus('选中资源文件：' + LclText(FResName));
  end;
end;

{ ============================== modal editors ============================= }

procedure TMainForm.ItemDialogChanged(Sender: TObject);
begin
  if not FHasProject then Exit;
  FDirty := True;
  UpdateFormCaption;
  if PageMain.ActivePage = TabContext then UpdateContextPreview
  else if PageMain.ActivePage = TabTask then UpdateTaskPreview
  else if PageMain.ActivePage = TabNumber then UpdateNumberPreview
  else if PageMain.ActivePage = TabCodeHouse then UpdateCodePreview;
end;

function TMainForm.OpenNodeDialog(AFocusScript: Boolean): Boolean;
var
  dlg: TItemEditorDialog;
  desc: string;
  n: TV2Node;
begin
  Result := False;
  if not FHasProject or (FContextNode = nil) then Exit;
  n := FContextNode;
  desc := '路径 ' + LclText(PathOfNodeIn(FProject, n)) + ' · ' + LclText(n.Cls);
  dlg := TItemEditorDialog.Create(Self);
  try
    dlg.ExpandScriptOnOpen := AFocusScript;
    dlg.OnChanged := ItemDialogChanged;
    dlg.BindNode(n, desc);
    dlg.Caption := '节点属性编辑器 - ' + desc;
    Result := dlg.ShowModal = mrOk;
    if Result then FDirty := True;
  finally
    dlg.Free;
  end;
  RebuildContextTree;
  SelectContextNode(n);
  UpdateContextPreview;
  UpdateFormCaption;
end;

function TMainForm.OpenTaskDialog(AFocusScript: Boolean): Boolean;
var
  dlg: TItemEditorDialog;
  desc: string;
  t: TV2Task;
begin
  Result := False;
  if not FHasProject or (FTaskNode = nil) or (FTaskNode = FProject.TaskRoot) then
  begin
    if not FHasProject or (FTaskNode = nil) then Exit;
  end;
  t := FTaskNode;
  desc := '路径 ' + LclText(PathOfTaskIn(FProject, t)) + ' · ' + LclText(t.Cls);
  dlg := TItemEditorDialog.Create(Self);
  try
    dlg.ExpandScriptOnOpen := AFocusScript;
    dlg.OnChanged := ItemDialogChanged;
    dlg.BindTask(t, desc);
    dlg.Caption := '任务属性编辑器 - ' + desc;
    Result := dlg.ShowModal = mrOk;
    if Result then FDirty := True;
  finally
    dlg.Free;
  end;
  RebuildTaskTree;
  SelectTaskNode(t);
  UpdateTaskPreview;
  UpdateFormCaption;
end;

function TMainForm.OpenNumberDialog(AFocusScript: Boolean): Boolean;
var
  dlg: TItemEditorDialog;
  desc: string;
  num: TV2Number;
begin
  Result := False;
  if not FHasProject or (FNumber = nil) then Exit;
  num := FNumber;
  desc := LclText(num.SymbolName);
  dlg := TItemEditorDialog.Create(Self);
  try
    dlg.ExpandScriptOnOpen := AFocusScript;
    dlg.OnChanged := ItemDialogChanged;
    dlg.BindNumber(num, desc);
    dlg.Caption := '数值模块属性编辑器 - ' + desc;
    Result := dlg.ShowModal = mrOk;
    if Result then FDirty := True;
  finally
    dlg.Free;
  end;
  FNumber := num;
  RebuildNumberList;
  UpdateNumberPreview;
  UpdateFormCaption;
end;

function TMainForm.OpenCodeDialog: Boolean;
var
  dlg: TItemEditorDialog;
  u: TV2ScriptUnit;
  desc: string;
begin
  Result := False;
  if not FHasProject or (FCodeIdx < 0) or (FCodeIdx >= FProject.ScriptUnits.Count) then Exit;
  u := TV2ScriptUnit(FProject.ScriptUnits[FCodeIdx]);
  desc := LclText(u.Name);
  dlg := TItemEditorDialog.Create(Self);
  try
    dlg.OnChanged := ItemDialogChanged;
    dlg.BindScriptUnit(u, desc);
    dlg.Caption := '脚本库单元编辑器 - ' + desc;
    Result := dlg.ShowModal = mrOk;
    if Result then FDirty := True;
  finally
    dlg.Free;
  end;
  RebuildCodeList;
  UpdateCodePreview;
  UpdateFormCaption;
end;

{ ============================== node actions ============================= }

function TMainForm.AllowedNodeClasses(Parent: TV2Node; L: TStringList): Boolean;
var
  cls: string;
begin
  L.Clear;
  if Parent = nil then
  begin
    L.Add('Interactive');
    Exit(True);
  end;
  cls := string(Parent.Cls);
  if SameText(cls, 'Root') or SameText(cls, 'Container') or
     SameText(cls, 'InteractiveSub') then
    L.Add('Interactive')
  else if SameText(cls, 'Interactive') then
  begin
    L.Add('InteractiveSub');
    L.Add('InteractivePopupBack');
    L.Add('Introduce');
    L.Add('Container');
  end
  else if SameText(cls, 'Introduce') then
    L.Add('Interactive')
  else
    L.Add('InteractiveSub');
  Result := L.Count > 0;
end;

procedure TMainForm.BtnNewNodeClick(Sender: TObject);
begin
  if not FHasProject or (FProject = nil) then Exit;
  if FContextNode = nil then FContextNode := FProject.Root;
  NewNodePopup.Popup(Mouse.CursorPos.X, Mouse.CursorPos.Y);
end;

procedure TMainForm.NewNodePopupPopup(Sender: TObject);
var
  allowed: TStringList;
  i: Integer;
  m: TMenuItem;
begin
  allowed := TStringList.Create;
  try
    AllowedNodeClasses(FContextNode, allowed);
    for i := 0 to NewNodePopup.Items.Count - 1 do
    begin
      m := NewNodePopup.Items[i];
      m.Enabled := allowed.IndexOf(m.Hint) >= 0;
    end;
  finally
    allowed.Free;
  end;
end;

procedure TMainForm.NewNodeClassClick(Sender: TObject);
var
  cls: string;
  parent, newNode: TV2Node;
  allowed: TStringList;
begin
  if not (Sender is TMenuItem) then Exit;
  cls := TMenuItem(Sender).Hint;
  if cls = '' then Exit;
  if not FHasProject or (FProject = nil) then Exit;
  parent := FContextNode;
  if parent = nil then parent := FProject.Root;
  allowed := TStringList.Create;
  try
    AllowedNodeClasses(parent, allowed);
    if allowed.IndexOf(cls) < 0 then
    begin
      SetStatus('当前节点下不允许添加 ' + cls);
      Exit;
    end;
  finally
    allowed.Free;
  end;
  newNode := parent.AddChild(U8Text(cls), NextChildNodeID(parent));
  newNode.Text := U8Text('新' + cls);
  newNode.Expanded := SameText(cls, 'Interactive') or SameText(cls, 'Container');
  newNode.Visible := True;
  newNode.LinkTaskProgress := -1;
  newNode.ActiveOriginTextIndex := -1;
  newNode.ActivePlanIndex := -1;
  if SameText(cls, 'Interactive') then
    newNode.OriginText.Add(U8Text('在这里输入章节正文。'));
  FDirty := True;
  FContextNode := newNode;
  RebuildContextTree;
  UpdateContextPreview;
  UpdateFormCaption;
  LogLine('已新建 ' + cls + ' 节点，路径 ' + LclText(PathOfNodeIn(FProject, newNode)) + '；双击可编辑属性与脚本。');
  SetStatus('已新建节点：' + cls);
end;

procedure TMainForm.PMContextNewClick(Sender: TObject);
begin
  BtnNewNodeClick(Sender);
end;

procedure TMainForm.PMContextPropClick(Sender: TObject);
begin
  OpenNodeDialog(False);
end;

procedure TMainForm.PMContextUpClick(Sender: TObject);
begin
  MoveContextNode(-1);
end;

procedure TMainForm.PMContextDownClick(Sender: TObject);
begin
  MoveContextNode(1);
end;

procedure TMainForm.PMContextDeleteClick(Sender: TObject);
begin
  BtnDeleteNodeClick(Sender);
end;

procedure TMainForm.BtnPropNodeClick(Sender: TObject);
begin
  OpenNodeDialog(False);
end;

procedure TMainForm.BtnNodeScriptClick(Sender: TObject);
begin
  OpenNodeDialog(True);
end;

function TMainForm.FindNodePlacement(Target: TV2Node; out Parent: TV2Node;
  out Index: Integer): Boolean;
var
  found: Boolean;

  procedure Walk(N: TV2Node);
  var
    i: Integer;
    child: TV2Node;
  begin
    if found or (N = nil) then Exit;
    for i := 0 to N.Children.Count - 1 do
    begin
      child := TV2Node(N.Children[i]);
      if child = Target then
      begin
        Parent := N;
        Index := i;
        found := True;
        Exit;
      end;
      Walk(child);
      if found then Exit;
    end;
  end;

begin
  Parent := nil;
  Index := -1;
  found := False;
  if (FProject <> nil) and (FProject.Root <> nil) and (Target <> nil) and
     (Target <> FProject.Root) then
    Walk(FProject.Root);
  Result := found;
end;

procedure TMainForm.MoveContextNode(Delta: Integer);
var
  parent: TV2Node;
  idx, j: Integer;
  tmp: Pointer;
begin
  if not FHasProject or (FProject = nil) or (FContextNode = nil) then Exit;
  if FContextNode = FProject.Root then
  begin
    SetStatus('根节点不可移动');
    Exit;
  end;
  if not FindNodePlacement(FContextNode, parent, idx) then Exit;
  j := idx + Delta;
  if (j < 0) or (j >= parent.Children.Count) then Exit;
  tmp := parent.Children[idx];
  parent.Children[idx] := parent.Children[j];
  parent.Children[j] := tmp;
  FDirty := True;
  RebuildContextTree;
  UpdateFormCaption;
  SetStatus('已移动节点：' + LclText(PathOfNodeIn(FProject, FContextNode)));
end;

procedure TMainForm.BtnNodeUpClick(Sender: TObject);
begin
  MoveContextNode(-1);
end;

procedure TMainForm.BtnNodeDownClick(Sender: TObject);
begin
  MoveContextNode(1);
end;

procedure TMainForm.BtnDeleteNodeClick(Sender: TObject);
var
  target: TV2Node;
  msg: string;
begin
  if not FHasProject or (FProject = nil) or (FContextNode = nil) then Exit;
  target := FContextNode;
  if target = FProject.Root then
  begin
    SetStatus('根节点不可删除');
    Exit;
  end;
  msg := '确定删除节点及其全部子节点吗？' + LineEnding + ContextCaption(target);
  if not ConfirmAction(msg) then Exit;
  if RemoveNode(FProject, target) then
  begin
    FDirty := True;
    FContextNode := FProject.Root;
    RebuildContextTree;
    UpdateFormCaption;
    LogLine('已删除节点：' + LclText(target.Text));
    SetStatus('已删除节点');
  end;
end;

procedure TMainForm.BtnExpandAllClick(Sender: TObject);
begin
  ExpandContextSubtree(True);
end;

procedure TMainForm.BtnCollapseAllClick(Sender: TObject);
begin
  ExpandContextSubtree(False);
end;

procedure TMainForm.ExpandContextSubtree(AExpand: Boolean);
var
  i: Integer;
begin
  if not FHasProject then Exit;
  if AExpand then
    TreeContext.FullExpand
  else
    TreeContext.FullCollapse;
  if FProject <> nil then
  begin
    for i := 0 to FContextSels.Count - 1 do
      if TContextSel(FContextSels[i]).Node <> nil then
        TContextSel(FContextSels[i]).Node.Expanded := AExpand;
    FDirty := True;
    UpdateFormCaption;
  end;
end;

procedure TMainForm.ContextPopupPopup(Sender: TObject);
var
  n: TV2Node;
  allowed: TStringList;
begin
  if not FHasProject or (FContextNode = nil) then
  begin
    PMContextNew.Enabled := False;
    PMContextProp.Enabled := False;
    PMContextUp.Enabled := False;
    PMContextDown.Enabled := False;
    PMContextDelete.Enabled := False;
    PMContextExpand.Enabled := False;
    PMContextCollapse.Enabled := False;
    Exit;
  end;
  n := FContextNode;
  allowed := TStringList.Create;
  try
    PMContextNew.Enabled := AllowedNodeClasses(n, allowed);
  finally
    allowed.Free;
  end;
  PMContextProp.Enabled := True;
  PMContextUp.Enabled := n <> FProject.Root;
  PMContextDown.Enabled := n <> FProject.Root;
  PMContextDelete.Enabled := n <> FProject.Root;
  PMContextExpand.Enabled := n.Children.Count > 0;
  PMContextCollapse.Enabled := n.Children.Count > 0;
end;

procedure TMainForm.PMContextExpandClick(Sender: TObject);
begin
  if (TreeContext.Selected <> nil) then
    TreeContext.Selected.Expand(True);
  if FContextNode <> nil then
  begin
    FContextNode.Expanded := True;
    FDirty := True;
    UpdateFormCaption;
  end;
end;

procedure TMainForm.PMContextCollapseClick(Sender: TObject);
begin
  if (TreeContext.Selected <> nil) then
    TreeContext.Selected.Collapse(False);
  if FContextNode <> nil then
  begin
    FContextNode.Expanded := False;
    FDirty := True;
    UpdateFormCaption;
  end;
end;

{ ============================== task actions ============================= }

procedure TMainForm.BtnNewTaskClick(Sender: TObject);
var
  parent, newTask: TV2Task;
begin
  if not FHasProject or (FProject = nil) or (FProject.TaskRoot = nil) then Exit;
  if (FTaskNode <> nil) and (FTaskNode <> FProject.TaskRoot) then
    parent := FTaskNode
  else
    parent := FProject.TaskRoot;
  newTask := AddChildTask(parent);
  if newTask = nil then Exit;
  FDirty := True;
  FTaskNode := newTask;
  RebuildTaskTree;
  UpdateTaskPreview;
  UpdateFormCaption;
  LogLine('已新建任务：' + LclText(newTask.Name));
  SetStatus('已添加任务：' + LclText(newTask.Name));
end;

procedure TMainForm.BtnPropTaskClick(Sender: TObject);
begin
  OpenTaskDialog(False);
end;

procedure TMainForm.BtnTaskScriptClick(Sender: TObject);
begin
  OpenTaskDialog(True);
end;

function TMainForm.FindTaskPlacement(Target: TV2Task; out Parent: TV2Task;
  out Index: Integer): Boolean;
var
  found: Boolean;

  procedure Walk(T: TV2Task);
  var
    i: Integer;
    child: TV2Task;
  begin
    if found or (T = nil) then Exit;
    for i := 0 to T.Children.Count - 1 do
    begin
      child := TV2Task(T.Children[i]);
      if child = Target then
      begin
        Parent := T;
        Index := i;
        found := True;
        Exit;
      end;
      Walk(child);
      if found then Exit;
    end;
  end;

begin
  Parent := nil;
  Index := -1;
  found := False;
  if (FProject <> nil) and (FProject.TaskRoot <> nil) and (Target <> nil) and
     (Target <> FProject.TaskRoot) then
    Walk(FProject.TaskRoot);
  Result := found;
end;

procedure TMainForm.MoveTaskNode(Delta: Integer);
var
  parent: TV2Task;
  idx, j: Integer;
  tmp: Pointer;
begin
  if not FHasProject or (FProject = nil) or (FTaskNode = nil) then Exit;
  if FTaskNode = FProject.TaskRoot then
  begin
    SetStatus('任务根节点不可移动');
    Exit;
  end;
  if not FindTaskPlacement(FTaskNode, parent, idx) then Exit;
  j := idx + Delta;
  if (j < 0) or (j >= parent.Children.Count) then Exit;
  tmp := parent.Children[idx];
  parent.Children[idx] := parent.Children[j];
  parent.Children[j] := tmp;
  FDirty := True;
  RebuildTaskTree;
  UpdateFormCaption;
  SetStatus('已移动任务：' + LclText(FTaskNode.Name));
end;

procedure TMainForm.BtnTaskUpClick(Sender: TObject);
begin
  MoveTaskNode(-1);
end;

procedure TMainForm.BtnTaskDownClick(Sender: TObject);
begin
  MoveTaskNode(1);
end;

procedure TMainForm.BtnDeleteTaskClick(Sender: TObject);
var
  target: TV2Task;
  msg: string;
begin
  if not FHasProject or (FProject = nil) or (FTaskNode = nil) then Exit;
  target := FTaskNode;
  if target = FProject.TaskRoot then
  begin
    SetStatus('任务根节点不可删除');
    Exit;
  end;
  msg := '确定删除任务及其全部子任务吗？' + LineEnding + TaskCaption(target);
  if not ConfirmAction(msg) then Exit;
  if RemoveTask(FProject, target) then
  begin
    FDirty := True;
    FTaskNode := FProject.TaskRoot;
    RebuildTaskTree;
    UpdateFormCaption;
    LogLine('已删除任务：' + LclText(target.Name));
    SetStatus('已删除任务');
  end;
end;

procedure TMainForm.TaskPopupPopup(Sender: TObject);
var
  t: TV2Task;
begin
  if not FHasProject or (FTaskNode = nil) then
  begin
    PMTaskNew.Enabled := False;
    PMTaskProp.Enabled := False;
    PMTaskUp.Enabled := False;
    PMTaskDown.Enabled := False;
    PMTaskDelete.Enabled := False;
    Exit;
  end;
  t := FTaskNode;
  PMTaskNew.Enabled := True;
  PMTaskProp.Enabled := True;
  PMTaskUp.Enabled := t <> FProject.TaskRoot;
  PMTaskDown.Enabled := t <> FProject.TaskRoot;
  PMTaskDelete.Enabled := t <> FProject.TaskRoot;
end;

procedure TMainForm.PMTaskNewClick(Sender: TObject);
begin
  BtnNewTaskClick(Sender);
end;

procedure TMainForm.PMTaskPropClick(Sender: TObject);
begin
  OpenTaskDialog(False);
end;

procedure TMainForm.PMTaskUpClick(Sender: TObject);
begin
  MoveTaskNode(-1);
end;

procedure TMainForm.PMTaskDownClick(Sender: TObject);
begin
  MoveTaskNode(1);
end;

procedure TMainForm.PMTaskDeleteClick(Sender: TObject);
begin
  BtnDeleteTaskClick(Sender);
end;

{ ============================== number actions =========================== }

procedure TMainForm.NumberFilterChanged(Sender: TObject);
begin
  if FHasProject then
    RebuildNumberList;
end;

procedure TMainForm.BtnNewNumberClick(Sender: TObject);
var
  num: TV2Number;
begin
  if not FHasProject or (FProject = nil) then Exit;
  num := AddNumber(FProject);
  if num = nil then Exit;
  FDirty := True;
  if EdNumberFilter.Text <> '' then
  begin
    FLoadingLists := True;
    try
      EdNumberFilter.Text := '';
    finally
      FLoadingLists := False;
    end;
  end;
  FNumber := num;
  RebuildNumberList;
  UpdateNumberPreview;
  UpdateFormCaption;
  LogLine('已添加数值模块：' + LclText(num.SymbolName));
  SetStatus('已添加数值模块：' + LclText(num.SymbolName));
end;

procedure TMainForm.BtnPropNumberClick(Sender: TObject);
begin
  OpenNumberDialog(False);
end;

procedure TMainForm.BtnDeleteNumberClick(Sender: TObject);
var
  target: TV2Number;
  msg: string;
begin
  if not FHasProject or (FProject = nil) or (FNumber = nil) then Exit;
  target := FNumber;
  msg := '确定删除数值模块吗？' + LineEnding + LclText(target.SymbolName);
  if not ConfirmAction(msg) then Exit;
  if RemoveNumber(FProject, target) then
  begin
    FDirty := True;
    FNumber := nil;
    RebuildNumberList;
    UpdateNumberPreview;
    UpdateFormCaption;
    LogLine('已删除数值模块：' + LclText(target.SymbolName));
    SetStatus('已删除数值模块');
  end;
end;

procedure TMainForm.BtnNumberUpClick(Sender: TObject);
var
  i: Integer;
  tmp: Pointer;
begin
  if not FHasProject or (FProject = nil) or (FNumber = nil) then Exit;
  i := FProject.Numbers.IndexOf(FNumber);
  if i <= 0 then Exit;
  tmp := FProject.Numbers[i - 1];
  FProject.Numbers[i - 1] := FProject.Numbers[i];
  FProject.Numbers[i] := tmp;
  FDirty := True;
  RebuildNumberList;
  UpdateFormCaption;
  SetStatus('已上移数值模块：' + LclText(FNumber.SymbolName));
end;

procedure TMainForm.BtnNumberDownClick(Sender: TObject);
var
  i: Integer;
  tmp: Pointer;
begin
  if not FHasProject or (FProject = nil) or (FNumber = nil) then Exit;
  i := FProject.Numbers.IndexOf(FNumber);
  if (i < 0) or (i >= FProject.Numbers.Count - 1) then Exit;
  tmp := FProject.Numbers[i + 1];
  FProject.Numbers[i + 1] := FProject.Numbers[i];
  FProject.Numbers[i] := tmp;
  FDirty := True;
  RebuildNumberList;
  UpdateFormCaption;
  SetStatus('已下移数值模块：' + LclText(FNumber.SymbolName));
end;

{ ============================== code house =============================== }

procedure TMainForm.BtnNewCodeClick(Sender: TObject);
var
  idx: Integer;
begin
  if not FHasProject or (FProject = nil) then Exit;
  AddScriptUnit(FProject);
  idx := FProject.ScriptUnits.Count - 1;
  if idx < 0 then Exit;
  FDirty := True;
  FCodeIdx := idx;
  RebuildCodeList;
  UpdateCodePreview;
  UpdateFormCaption;
  LogLine('已添加脚本库单元：' + LclText(TV2ScriptUnit(FProject.ScriptUnits[idx]).Name));
  SetStatus('已添加脚本库单元');
end;

procedure TMainForm.BtnPropCodeClick(Sender: TObject);
begin
  OpenCodeDialog;
end;

procedure TMainForm.BtnCodeScriptClick(Sender: TObject);
begin
  OpenCodeDialog;
end;

procedure TMainForm.BtnDeleteCodeClick(Sender: TObject);
var
  nm: string;
begin
  if not FHasProject or (FCodeIdx < 0) or (FCodeIdx >= FProject.ScriptUnits.Count) then Exit;
  if not ConfirmAction('确定删除该脚本库单元吗？') then Exit;
  nm := LclText(TV2ScriptUnit(FProject.ScriptUnits[FCodeIdx]).Name);
  if RemoveScriptUnit(FProject, FCodeIdx) then
  begin
    FDirty := True;
    FCodeIdx := -1;
    RebuildCodeList;
    UpdateCodePreview;
    UpdateFormCaption;
    LogLine('已删除脚本库单元：' + nm);
    SetStatus('已删除脚本库单元');
  end;
end;

{ ============================== resource file ============================ }

procedure TMainForm.BtnAddResourceClick(Sender: TObject);
var
  res: UTF8String;
begin
  if not FHasProject or (FProject = nil) then Exit;
  if FProjectDir <> '' then
    OpenResDialog.InitialDir := ExcludeTrailingPathDelimiter(string(FProjectDir));
  if not OpenResDialog.Execute then Exit;
  if not AddResourceFile(FProject, FProjectDir, U8Text(OpenResDialog.FileName), res) then
  begin
    ShowMessage('添加资源失败，请检查源文件和目录写入权限。');
    Exit;
  end;
  FDirty := True;
  FResName := res;
  RebuildResourceList;
  UpdateResourcePreview;
  UpdateFormCaption;
  LogLine('已添加资源：' + LclText(res));
  SetStatus('已添加资源：' + LclText(res));
end;

procedure TMainForm.BtnDeleteResourceClick(Sender: TObject);
var
  i: Integer;
  nm: string;
begin
  if not FHasProject or (FProject = nil) or (FResName = '') then Exit;
  if not ConfirmAction('确定从工程引用中移除该资源吗？（不会删除 resources 目录中的文件）') then Exit;
  nm := LclText(FResName);
  for i := 0 to FProject.ResourceNames.Count - 1 do
    if SameText(string(FProject.ResourceNames[i]), string(FResName)) then
    begin
      FProject.ResourceNames.Delete(i);
      Break;
    end;
  FDirty := True;
  FResName := '';
  RebuildResourceList;
  UpdateResourcePreview;
  UpdateFormCaption;
  LogLine('已从工程引用中移除资源：' + nm);
  SetStatus('已移除资源引用：' + nm);
end;

procedure TMainForm.BtnRefreshResourceClick(Sender: TObject);
begin
  RebuildResourceList;
  UpdateResourcePreview;
  SetStatus('资源列表已刷新');
end;

{ ============================== module info ============================== }

procedure TMainForm.ModuleChanged(Sender: TObject);
begin
  if FLoadingModule or not FHasProject then Exit;
  FDirty := True;
  UpdateFormCaption;
end;

procedure TMainForm.BtnApplyModuleClick(Sender: TObject);
begin
  if not FHasProject then Exit;
  ApplyModuleInfo;
  FDirty := True;
  UpdateFormCaption;
  LogLine('模块信息已应用到内存模型（尚未保存到磁盘）。');
  SetStatus('模块信息已应用');
end;

{ ============================== validation =============================== }

function TMainForm.RunValidationToLog: Boolean;
var
  v: TContextValidation;
begin
  Result := False;
  if not FHasProject or (FProject = nil) then Exit;
  ApplyModuleInfo;
  v := ValidateProject(FProject, FProjectDir + U8Text('resources'));
  try
    MemoLog.Lines.Clear;
    v.SaveToLines(MemoLog.Lines);
    Result := v.Ok;
    if Result then
    begin
      LogLine('验证通过：' + LclText(v.Summary));
      SetStatus('验证通过：' + LclText(v.Summary));
    end
    else
    begin
      LogLine('验证未通过：' + LclText(v.Summary));
      SetStatus('验证未通过：' + LclText(v.Summary));
    end;
  finally
    v.Free;
  end;
end;

{ ============================== file actions ============================= }

function TMainForm.ConfirmDiscard: Boolean;
begin
  if (not FDirty) or FSmokeMode then Exit(True);
  Result := MessageDlg('当前工程有未保存的修改，确定放弃？', mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

function TMainForm.ConfirmAction(const Msg: string): Boolean;
begin
  if FSmokeMode then Exit(True);
  Result := MessageDlg(Msg, mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

function TMainForm.SaveProject: Boolean;
var
  saveNode: TV2Node;
  saveTask: TV2Task;
  saveNum: TV2Number;
  saveCode: Integer;
  saveRes: UTF8String;
begin
  Result := False;
  if not FHasProject or (FProject = nil) then Exit;
  if FProjectDir = '' then
    Exit(SaveProjectAs);
  ApplyModuleInfo;
  if not SaveProjectToDir(FProject, FProjectDir) then
  begin
    ShowMessage('保存 project.json 失败，请检查目录写入权限。');
    Exit;
  end;
  saveNode := FContextNode;
  saveTask := FTaskNode;
  saveNum := FNumber;
  saveCode := FCodeIdx;
  saveRes := FResName;
  FDirty := False;
  RebuildAll;
  FContextNode := saveNode;
  FTaskNode := saveTask;
  FNumber := saveNum;
  FCodeIdx := saveCode;
  FResName := saveRes;
  if not FLoadingTree then
  begin
    SelectContextNode(saveNode);
    SelectTaskNode(saveTask);
    RebuildNumberList;
    RebuildCodeList;
    RebuildResourceList;
  end;
  UpdateFormCaption;
  LogLine('已保存 project.json：' + string(FProjectDir));
  SetStatus('已保存 project.json');
  Result := True;
end;

function TMainForm.SaveProjectAs: Boolean;
begin
  Result := False;
  if not FHasProject or (FProject = nil) then Exit;
  if FProjectDir <> '' then
    SelectProjectDialog.InitialDir := ExcludeTrailingPathDelimiter(string(FProjectDir));
  SelectProjectDialog.Title := '选择保存工程目录（project.json 将写入该目录）';
  if not SelectProjectDialog.Execute then Exit;
  FProjectDir := U8Text(IncludeTrailingPathDelimiter(SelectProjectDialog.FileName));
  Result := SaveProject;
end;

function TMainForm.LoadProjectDir(const Dir: string; Quiet: Boolean): Boolean;
var
  d: string;
  p: TV2Project;
begin
  Result := False;
  if not Quiet and not ConfirmDiscard then Exit;
  ClearProjectState;
  d := IncludeTrailingPathDelimiter(Dir);
  try
    p := TV2Project.Create;
    try
      p.LoadJsonFile(U8Text(d) + U8Text('project.json'));
    except
      on E: Exception do
      begin
        p.Free;
        UpdateFormCaption;
        if not Quiet then
          ShowMessage('打开工程失败：' + E.Message);
        Exit;
      end;
    end;
    FProject := p;
    FProjectDir := U8Text(d);
    FHasProject := True;
    FDirty := False;
    FLoadingTree := True;
    FLoadingLists := True;
    try
      FContextNode := FindFirstInteractive(FProject);
      if FContextNode = nil then
        FContextNode := FProject.Root;
      FTaskNode := FProject.TaskRoot;
      FNumber := nil;
      FCodeIdx := -1;
      FResName := '';
    finally
      FLoadingTree := False;
      FLoadingLists := False;
    end;
    LoadModuleInfo;
    RebuildAll;
    SelectContextNode(FContextNode);
    RebuildTaskTree;
    SelectTaskNode(FTaskNode);
    RebuildNumberList;
    RebuildCodeList;
    RebuildResourceList;
    LogLine('已加载 v2 工程：' + LclText(FProject.Title) + '（节点 ' +
      IntToStr(CountNodesIn(FProject.Root)) + '，任务 ' +
      IntToStr(CountTasksIn(FProject.TaskRoot) - 1) + '）');
    SetStatus('已加载 v2 工程：' + LclText(FProject.Title));
    UpdateFormCaption;
    Result := True;
  except
    on E: Exception do
    begin
      ClearProjectState;
      if not Quiet then
        ShowMessage('打开工程失败：' + E.Message);
      Result := False;
    end;
  end;
end;

procedure TMainForm.MenuItemFileNewClick(Sender: TObject);
var
  ch: TV2Node;
begin
  if not ConfirmDiscard then Exit;
  ClearProjectState;
  FProject := TV2Project.Create;
  FProject.Title := U8Text('新对话工程');
  FProject.Root.Expanded := True;
  ch := FProject.Root.AddChild('Interactive', 1);
  ch.Text := U8Text('序章');
  ch.Expanded := True;
  ch.OriginText.Add(U8Text('新对话从这里开始。'));
  FProject.Root.Entry := U8Text('0:1');
  FProjectDir := '';
  FHasProject := True;
  FDirty := True;
  FContextNode := ch;
  FTaskNode := FProject.TaskRoot;
  FNumber := nil;
  FCodeIdx := -1;
  FResName := '';
  LoadModuleInfo;
  RebuildAll;
  SelectContextNode(ch);
  RebuildTaskTree;
  SelectTaskNode(FTaskNode);
  LogLine('已新建空白对话工程，请使用 File > 另存为 选择目录保存。');
  SetStatus('已新建对话工程（未保存）');
  UpdateFormCaption;
end;

procedure TMainForm.MenuItemFileOpenClick(Sender: TObject);
begin
  if SelectProjectDialog.Execute then
    LoadProjectDir(SelectProjectDialog.FileName, False);
end;

procedure TMainForm.MenuItemFileSaveClick(Sender: TObject);
begin
  SaveProject;
end;

procedure TMainForm.MenuItemFileSaveAsClick(Sender: TObject);
begin
  SaveProjectAs;
end;

procedure TMainForm.MenuItemFileExitClick(Sender: TObject);
begin
  Close;
end;

{ ============================== compile menu ============================= }

procedure TMainForm.MenuItemCompileScriptClick(Sender: TObject);
begin
  if not FHasProject then Exit;
  if PageMain.ActivePage = TabContext then
  begin
    if FContextNode <> nil then OpenNodeDialog(True);
  end
  else if PageMain.ActivePage = TabTask then
  begin
    if FTaskNode <> nil then OpenTaskDialog(True);
  end
  else if PageMain.ActivePage = TabNumber then
  begin
    if FNumber <> nil then OpenNumberDialog(True);
  end
  else if PageMain.ActivePage = TabCodeHouse then
    OpenCodeDialog
  else
    SetStatus('请先切换到有脚本的对象页签（Context / Task / Number / Code House）');
end;

procedure TMainForm.MenuItemCompileCleanCacheClick(Sender: TObject);
begin
  LogLine('当前引擎使用 Z.PascalScript 即时编译，不再产生旧版磁盘字节码缓存；无需清理缓存目录。');
  SetStatus('无磁盘字节码缓存需要清理');
end;

procedure TMainForm.MenuItemCompileValidateClick(Sender: TObject);
begin
  if not FHasProject then Exit;
  ApplyModuleInfo;
  RunValidationToLog;
end;

procedure TMainForm.LaunchRunner;
var
  runner: string;
  proc: TProcess;
begin
  if not FHasProject then Exit;
  ApplyModuleInfo;
  if FDirty or (FProjectDir = '') then
  begin
    if not SaveProject then Exit;
  end;
  runner := ExtractFilePath(ParamStr(0)) + 'zcontext_runner.exe';
  if not FileExists(runner) then
  begin
    LogLine('未找到运行器：' + runner);
    ShowMessage('未找到运行器：' + runner + LineEnding + '请先构建 zcontext_runner。');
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
    LogLine('已启动运行预览：' + runner + ' ' + string(FProjectDir));
    SetStatus('已启动运行预览');
  except
    on E: Exception do
    begin
      LogLine('启动运行预览失败：' + E.Message);
      ShowMessage('启动运行预览失败：' + E.Message);
    end;
  end;
end;

procedure TMainForm.MenuItemCompileSimulateClick(Sender: TObject);
begin
  LaunchRunner;
end;

procedure TMainForm.MenuItemCompilePackClick(Sender: TObject);
var
  outFile: UTF8String;
begin
  if not FHasProject or (FProject = nil) then Exit;
  ApplyModuleInfo;
  if not RunValidationToLog then
  begin
    ShowMessage('验证未通过，请先修复错误后再打包。');
    Exit;
  end;
  if FProjectDir <> '' then
    SavePackDialog.InitialDir := ExcludeTrailingPathDelimiter(string(FProjectDir));
  if FProject.StateFilePrefix <> '' then
    SavePackDialog.FileName := string(FProject.StateFilePrefix) + '.ctxpkg'
  else
    SavePackDialog.FileName := 'game.ctxpkg';
  if not SavePackDialog.Execute then Exit;
  outFile := U8Text(SavePackDialog.FileName);
  if PackProjectToFile(FProject, FProjectDir, outFile) then
  begin
    LogLine('已打包：' + SavePackDialog.FileName);
    SetStatus('已打包：' + SavePackDialog.FileName);
  end
  else
  begin
    LogLine('打包失败：请检查资源目录和输出路径。');
    ShowMessage('打包失败，请检查资源目录和输出路径。');
  end;
end;

procedure TMainForm.GenerateScriptTemplateForCurrent;
var
  script: TV2Script;
  what: string;
begin
  script := nil;
  what := '';
  if PageMain.ActivePage = TabContext then
  begin
    if FContextNode <> nil then
    begin
      script := FContextNode.Script;
      what := '节点 ' + LclText(PathOfNodeIn(FProject, FContextNode));
    end;
  end
  else if PageMain.ActivePage = TabTask then
  begin
    if FTaskNode <> nil then
    begin
      script := FTaskNode.Script;
      what := '任务 ' + LclText(PathOfTaskIn(FProject, FTaskNode));
    end;
  end
  else if PageMain.ActivePage = TabNumber then
  begin
    if FNumber <> nil then
    begin
      script := FNumber.Script;
      what := '数值 ' + LclText(FNumber.SymbolName);
    end;
  end;
  if script = nil then
  begin
    LogLine('当前页签没有可生成脚本模板的对象；请先在 Context / Task / Number 中选中对象。');
    SetStatus('请先选中节点、任务或数值模块');
    Exit;
  end;
  if script.Code.Count > 0 then
  begin
    LogLine('对象已有脚本代码，未覆盖：' + what);
    SetStatus('对象已有脚本代码，未覆盖');
    Exit;
  end;
  script.Code.Add('// Z.PascalScript 事件脚本模板');
  script.Code.Add('// 可在脚本库单元 Code House 中定义公共逻辑，再在此处调用');
  script.Code.Add('// 示例：Progress 回调中根据状态修改数值模块或输出提示');
  FDirty := True;
  if PageMain.ActivePage = TabContext then UpdateContextPreview
  else if PageMain.ActivePage = TabTask then UpdateTaskPreview
  else UpdateNumberPreview;
  UpdateFormCaption;
  LogLine('已为 ' + what + ' 生成脚本模板。');
  SetStatus('已生成脚本模板');
end;

procedure TMainForm.MenuItemCompileGenerateScriptClick(Sender: TObject);
begin
  if not FHasProject then Exit;
  GenerateScriptTemplateForCurrent;
end;

procedure TMainForm.MenuItemCompileMacroInfoClick(Sender: TObject);
var
  v: TContextValidation;
  msg: string;
begin
  if not FHasProject or (FProject = nil) then Exit;
  ApplyModuleInfo;
  v := ValidateProject(FProject, FProjectDir + U8Text('resources'));
  try
    msg := 'Title=' + LclText(FProject.Title) +
      ' | Author=' + LclText(FProject.Author) +
      ' | Web=' + LclText(FProject.Web) +
      ' | Nodes=' + IntToStr(CountNodesIn(FProject.Root)) +
      ' | Tasks=' + IntToStr(CountTasksIn(FProject.TaskRoot) - 1) +
      ' | Numbers=' + IntToStr(FProject.Numbers.Count) +
      ' | ScriptUnits=' + IntToStr(FProject.ScriptUnits.Count) +
      ' | Resources=' + IntToStr(FProject.ResourceNames.Count) +
      ' | ' + LclText(v.Summary);
    LogLine('模块 / 宏信息：' + msg);
  finally
    v.Free;
  end;
  SetStatus('已输出模块 / 宏信息到日志');
end;

procedure TMainForm.MenuItemCompileExportTransClick(Sender: TObject);
begin
  LogLine('导出翻译源功能在当前版本尚未启用，入口保留在 Compile 菜单。');
  SetStatus('导出翻译源尚未启用');
end;

procedure TMainForm.MenuItemCompileImportTransClick(Sender: TObject);
begin
  LogLine('导入翻译源功能在当前版本尚未启用，入口保留在 Compile 菜单。');
  SetStatus('导入翻译源尚未启用');
end;

{ ================================ smoke ================================== }

procedure TMainForm.RunSmoke;
var
  res, origLines, codeOrig: TStringList;
  msg, origText, origOrigin, nodePath, origNumName, origNumSym, smokeTmp: string;
  dlg: TItemEditorDialog;
  keepNode: TV2Node;
  num: TV2Number;
  t: TV2Task;
  p2: TV2Project;
  n2: TV2Node;
  v: TContextValidation;
begin
  FSmokeMode := True;
  res := TStringList.Create;
  msg := '';
  try
    try
      if not LoadProjectDir(SmokeDir, True) then
        raise Exception.Create('load failed');
      if TreeContext.Items.Count < 1 then
        raise Exception.Create('tree not populated');
      if FContextNode = nil then
        raise Exception.Create('default selection is nil');
      keepNode := FContextNode;

      { TreeView/modal node property roundtrip. }
      dlg := TItemEditorDialog.Create(nil);
      try
        dlg.BindNode(keepNode, 'smoke');
        origText := dlg.EdText.Text;
        dlg.EdText.Text := origText + ' *';
        if not dlg.ApplyEdits then
          raise Exception.Create('apply failed');
        if keepNode.Text <> U8Text(origText + ' *') then
          raise Exception.Create('edited text not applied');
        dlg.EdText.Text := origText;
        if not dlg.ApplyEdits then
          raise Exception.Create('restore apply failed');
        if keepNode.Text <> U8Text(origText) then
          raise Exception.Create('edited text not restored');

        { Script code editing roundtrip on the selected node. }
        if keepNode.Script <> nil then
        begin
          codeOrig := TStringList.Create;
          try
            codeOrig.Assign(keepNode.Script.Code);
            dlg.BindNode(keepNode, 'smoke');
            dlg.MemoScript.Lines.Assign(codeOrig);
            dlg.MemoScript.Lines.Add('// smoke');
            if not dlg.ApplyEdits then
              raise Exception.Create('script apply failed');
            if (keepNode.Script.Code.Count <> codeOrig.Count + 1) or
               (Trim(keepNode.Script.Code[keepNode.Script.Code.Count - 1]) <> '// smoke') then
              raise Exception.Create('script edit not applied');
            dlg.BindNode(keepNode, 'smoke');
            dlg.MemoScript.Lines.Assign(codeOrig);
            if not dlg.ApplyEdits then
              raise Exception.Create('script restore apply failed');
            if keepNode.Script.Code.Count <> codeOrig.Count then
              raise Exception.Create('script edit not restored');
          finally
            codeOrig.Free;
          end;
        end;
      finally
        dlg.Free;
      end;

      { Number property roundtrip. }
      if FProject.Numbers.Count > 0 then
      begin
        num := TV2Number(FProject.Numbers[0]);
        dlg := TItemEditorDialog.Create(nil);
        try
          dlg.BindNumber(num, 'smoke');
          origNumSym := dlg.EdSymbol.Text;
          origNumName := dlg.EdText.Text;
          if origNumSym = '' then
            raise Exception.Create('number symbol not populated');
          dlg.EdText.Text := origNumName + '测';
          if not dlg.ApplyEdits then
            raise Exception.Create('number apply failed');
          if num.Name <> U8Text(origNumName + '测') then
            raise Exception.Create('number edit not applied');
          dlg.BindNumber(num, 'smoke');
          dlg.EdText.Text := origNumName;
          if not dlg.ApplyEdits then
            raise Exception.Create('number restore failed');
          if num.Name <> U8Text(origNumName) then
            raise Exception.Create('number restore mismatch');
        finally
          dlg.Free;
        end;
      end;

      { Task property loading. }
      if (FProject.TaskRoot <> nil) and (FProject.TaskRoot.Children.Count > 0) then
      begin
        t := TV2Task(FProject.TaskRoot.Children[0]);
        dlg := TItemEditorDialog.Create(nil);
        try
          dlg.BindTask(t, 'smoke');
          if dlg.EdClass.Text <> LclText(t.Cls) then
            raise Exception.Create('task class not populated');
        finally
          dlg.Free;
        end;
      end;

      { Module information is loaded into the legacy tab controls. }
      if EdTitle.Text <> LclText(FProject.Title) then
        raise Exception.Create('project title not populated');

      { Optional GUI save + reload UTF-8 roundtrip (run only on a temp copy). }
      if SmokeSaveTest then
      begin
        smokeTmp := IncludeTrailingPathDelimiter(GetTempDir) + 'zctx_editor_smoke_save';
        ForceDirectories(ExcludeTrailingPathDelimiter(smokeTmp));
        smokeTmp := IncludeTrailingPathDelimiter(smokeTmp);
        if not SameText(string(keepNode.Cls), 'Interactive') then
        begin
          keepNode := FindFirstInteractive(FProject);
          if keepNode = nil then
            raise Exception.Create('save-test no Interactive node');
        end;
        nodePath := string(PathOfNodeIn(FProject, keepNode));
        origText := LclText(keepNode.Text);
        origLines := TStringList.Create;
        try
          origLines.Assign(keepNode.OriginText);
          dlg := TItemEditorDialog.Create(nil);
          try
            dlg.BindNode(keepNode, 'smoke-save');
            dlg.EdText.Text := origText + '·测';
            dlg.MemoMain.Lines.Add('，中文校验');
            if not dlg.ApplyEdits then
              raise Exception.Create('save-test apply failed');
          finally
            dlg.Free;
          end;
          if not SaveProjectToDir(FProject, U8Text(smokeTmp)) then
            raise Exception.Create('save-test save failed');
          p2 := TV2Project.Create;
          try
            p2.LoadJsonFile(U8Text(smokeTmp) + U8Text('project.json'));
            n2 := FindNodeByPath(p2, U8Text(nodePath));
            if n2 = nil then
              raise Exception.Create('save-test reload node missing');
            if n2.Text <> U8Text(origText + '·测') then
              raise Exception.Create('save-test utf8 title mismatch');
            if Pos(U8Text('，中文校验'), string(n2.OriginText.Text)) = 0 then
              raise Exception.Create('save-test utf8 memo mismatch');
          finally
            p2.Free;
          end;
          dlg := TItemEditorDialog.Create(nil);
          try
            dlg.BindNode(keepNode, 'smoke-restore');
            dlg.EdText.Text := origText;
            dlg.MemoMain.Lines.Assign(origLines);
            if not dlg.ApplyEdits then
              raise Exception.Create('save-test restore apply failed');
          finally
            dlg.Free;
          end;
          if not SaveProjectToDir(FProject, U8Text(smokeTmp)) then
            raise Exception.Create('save-test restore save failed');
          p2 := TV2Project.Create;
          try
            p2.LoadJsonFile(U8Text(smokeTmp) + U8Text('project.json'));
            n2 := FindNodeByPath(p2, U8Text(nodePath));
            if (n2 = nil) or (n2.Text <> U8Text(origText)) then
              raise Exception.Create('save-test restore mismatch');
          finally
            p2.Free;
          end;
        finally
          origLines.Free;
        end;
      end;

      v := ValidateProject(FProject, FProjectDir + U8Text('resources'));
      try
        MemoLog.Lines.Clear;
        v.SaveToLines(MemoLog.Lines);
        if not v.Ok then
          raise Exception.Create('validation failed: ' + v.Errors[0]);
        msg := 'RESULT: PASS project=' + ExtractFileName(ExcludeTrailingPathDelimiter(SmokeDir));
        msg := msg + ' tree=' + IntToStr(TreeContext.Items.Count);
        msg := msg + ' summary=' + LclText(v.Summary);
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
